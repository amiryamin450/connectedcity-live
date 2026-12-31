class User < ApplicationRecord
  paginates_per 100
  rolify

  acts_as_messageable
  # drift: the code before the one the app shows now still works, because it takes a while to switch apps on a phone and
  # type it. The next one works too, for phones whose clock is ahead.
  acts_as_google_authenticated issuer: 'ConnectedCity', drift: 30

  has_one :cart, dependent: :destroy
  has_many :locations
  has_many :favorites
  has_many :classified_listings
  has_many :redemptions
  has_many :coupons, through: :redemptions
  has_many :business_improvement_areas
  # A deleted user's manager rows used to stay behind, and a business's edit page then failed on them.
  has_many :managers, dependent: :destroy
  has_many :locations, through: :managers
  has_one :citizen_location, class_name: "Location", dependent: :destroy
  # Include default devise modules. Others available are:
  # :token_authenticatable, :confirmable,
  # :lockable, :timeoutable and :omniauthable
  devise :database_authenticatable, :registerable, :confirmable,
         :recoverable, :rememberable, :trackable, :validatable, :omniauthable,
         omniauth_providers: [:facebook]

  validates :first_name, presence: true, unless: ->(u) { u.persisted? && u.first_name_changed? }
  validates :last_name, presence: true, unless: ->(u) { u.persisted? && u.last_name_changed? }
  validates :phone_number, presence: true, on: :create

  rolify after_add: ->(u,_){ u.touch }, after_remove: ->(u,_){ u.touch }

  def has_role?(*args)
    Rails.cache.fetch([cache_key, 'has_role?', *args]) { super }
  end

  def has_favorite? location
    favorites.find_by_location_id location.id
  end

  def self.from_facebook(auth)
    where(auth.slice(:provider, :uid)).first_or_create do |user|
      user.provider = auth.provider
      user.uid = auth.uid
      user.email = auth.info.email
      user.name = auth.name
      user.skip_confirmation!
    end
  end


  def self.new_with_session(params, session)
    if session["devise.user_attributes"]
      new(session["devise.user_attributes"], without_protection: true) do |user|
        user.attributes = params
        user.valid?
      end
    else
      super
    end
  end


  def password_required?
    super && provider.blank?
  end

  def update_with_password(params, *options)
    if encrypted_password.blank?
      update_attributes(params, *options)
    else
      super
    end
  end

  # For the edit and delete buttons in views: the same rule as Ability, so one of the business's (or personal
  # profile's) managers, with no claim pending. Admins are checked separately.
  def can_manage_location?(location)
    location.present? && location.user_can_manage?(self)
  end

  # Your profile and the businesses you manage. A claim that waits doesn't count yet.
  def managed_locations
    locations.reject(&:claim_pending)
  end

  # The number next to "Messaging": messages to you and to the businesses you manage.
  def unread_messages_count
    @unread_messages_count ||= managed_locations.any? ? Message.unread_by(managed_locations.map(&:id)).count : 0
  end

  # Devise already keeps passwords and its own tokens out of JSON. These are the site's own two-step sign-in secrets,
  # which nobody should receive, admins included.
  def serializable_hash(options = nil)
    options = options.to_h.symbolize_keys
    super(options.merge(except: Array(options[:except]) | [:google_secret, :reset_code, :verifying_request_id]))
  end

  def has_locations?
    self.locations.size > 0
  end

  def mailboxer_email
    ""
  end

  def name
    [self.first_name, self.last_name].reject(&:blank?).join(" ")
  end

  def name=(name)
    if name.present?
      self.first_name, self.last_name = name.split(" ", 2)
    else
      self.first_name, self.last_name = nil
    end
  end

  # What's in the QR code, as a link that opens the authenticator app: a phone can't scan its own screen.
  def authenticator_link
    ROTP::TOTP.new(google_secret_value, issuer: google_issuer).provisioning_uri(google_label)
  end

  def profile
    location = Location.unscoped.where(email: email, is_profile: true).first
    unless location
      slug = name.presence || email.presence
      location = Location.new
      # location.slug = slug.parameterize
      location.user_id = self.id
      location.is_profile = true
      location.content = ''
      location.name = slug
      location.email = email
      location.vertical_market_categories << VerticalMarketCategory.find_by_slug('connectedcitizen')
      location.save
      location.users << self
    end
    location.reload
  end
end
