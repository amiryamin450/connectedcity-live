class NewHomeCommunity < ApplicationRecord

  belongs_to :city
  belongs_to :province
  belongs_to :neighborhood, optional: true
  belongs_to :location
  belongs_to :district, optional: true

  # For lists: everything except the projects of private profiles.
  scope :not_private, -> { joins(:location).merge(Location.not_private) }

  has_many :new_homes
  has_many :status_updates, as: :statusable, dependent: :destroy

  extend FriendlyId
  friendly_id :name, use: [:slugged, :history]

  geocoded_by :full_street_address
  after_validation :geocode
  accepts_nested_attributes_for :status_updates, allow_destroy: true

  has_attached_file :cover_photo, :styles => { :thumb => "100x178", :list => "168x80" },
  :url => "/system/new_home_communities/cover_photo/:id/:style/:basename.:extension",
  :path => ":rails_root/public/system/new_home_communities/cover_photo/:id/:style/:basename.:extension"

  has_attached_file :logo, :styles => { :thumb => "70x55", :list => "168x80", :bia_display => "250x100"},
  :url => "/system/new_home_communities/logo/:id/:style/:basename.:extension",
  :path => ":rails_root/public/system/new_home_communities/logo/:id/:style/:basename.:extension"

  validates_attachment_content_type :cover_photo, :logo, content_type: %w[image/jpeg image/png image/gif image/webp image/bmp], message: 'must be a picture (JPG, PNG, GIF or WebP)'

  STYLES = %w(Condominiums Houses Townhomes)

  def vertical_markets
    VerticalMarket.where(id: 19)
  end

  def vertical_market_categories
    nil
  end

  def full_street_address
    if city and province
      [address, city.name, province.name, 'CA', postal_code].compact.join(', ')
    else
      ''
    end
  end

  def geo_location
    {:lat => latitude, :long => longitude}
  end


  before_save do
    self.neighborhood = Neighborhood.calculate(self.longitude, self.latitude) if self.geocoded?
    self.district = self.neighborhood.district if self.neighborhood.present? and self.neighborhood.district.present?
  end

  searchable do
    text :name, boost: 5
    text :address, boost: 3
    text :description, :highlights
  end
end
