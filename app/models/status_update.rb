class StatusUpdate < ApplicationRecord
  belongs_to :statusable, polymorphic: true

  belongs_to :location, foreign_key: "statusable_id"
  # belongs_to :location, -> { joins(:status_updates).where(status_updates: { statusable_type: "Location" }) }, foreign_key: "statusable_id"
  belongs_to :district, optional: true
  belongs_to :neighborhood, optional: true
  belongs_to :city, optional: true
  belongs_to :province, optional: true
  belongs_to :category, optional: true

  default_scope { order('created_at DESC') }

  has_attached_file :image, :styles => { :thumb => "40x40#", :large => "320x>"},
                    :url => "/system/status_update/:id/:style/:basename.:extension",
                    :path => ":rails_root/public/system/status_update/:id/:style/:basename.:extension"

  validates_attachment_presence :image

  attr_accessor :social_profile_ids

  # Market Updates are written in a rich text editor. Only this formatting is kept, and the limit
  # counts the text a reader sees, not the HTML around it.
  ALLOWED_TAGS = %w[b strong i em u p div br ul ol li].freeze
  MAX_VISIBLE_CHARACTERS = 1000

  before_validation :clean_content, if: :will_save_change_to_content?

  validates :content, presence: true, length: { maximum: 20_000 }
  validate :visible_content_within_limit

  validates_attachment_size :image, less_than: 5.megabytes
  validates_attachment_content_type :image, content_type: /\Aimage\/.*\Z/, message: "Please upload a valid image. Accepted types include jpg, png."

  def self.ransackable_attributes(auth_object = nil)
    ["category_id", "city_id", "content", "created_at", "district_id", "id", "image_content_type", "image_file_name", "image_file_size", "image_updated_at", "latitude", "longitude", "neighborhood_id", "provider", "province_id", "statusable_id", "statusable_type", "title", "updated_at", "vertical_market_categories", "vertical_markets"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["city", "district", "location", "neighborhood", "province"]
  end

  before_validation do
    if self.statusable
      self.district_id = self.statusable.district_id
      self.neighborhood_id = self.statusable.neighborhood_id
      self.city_id = self.statusable.city_id
      self.province_id = self.statusable.province_id
      self.vertical_markets = self.statusable.vertical_markets.first.id if self.statusable.vertical_markets
      self.vertical_market_categories = self.statusable.vertical_market_categories.first.id if self.statusable.vertical_market_categories
    end
  end

  def geo_location
    {:lat => latitude, :long => longitude}
  end

  # TODO Should this be done asynchronously?
  # def push
  #   return if social_profile_ids.nil? || social_profile_ids.empty?

  #   if statusable.respond_to?(:social_profiles) && statusable.social_profiles.any?
  #     statusable.social_profiles.each do |social_profile|
  #       next unless social_profile_ids.include?(social_profile.id.to_s)

  #       case social_profile.social_network
  #       when :twitter
  #         begin
  #           client = Twitter::REST::Client.new do |config|
  #             config.consumer_key = Settings.twitter_consumer_key
  #             config.consumer_secret = Settings.twitter_consumer_secret
  #             config.access_token = social_profile.access_token
  #             config.access_token_secret = social_profile.access_token_secret
  #           end

  #           if image.present? && image.is_a?(Paperclip::Attachment)
  #             client.update_with_media content, open(image.path)
  #           else
  #             client.update content
  #           end
  #         rescue
  #         end
  #       when :facebook
  #         begin
  #           api = Koala::Facebook::API.new social_profile.access_token

  #           if image.present? && image.is_a?(Paperclip::Attachment)
  #             api.put_picture image.path, image.content_type, message: content
  #           else
  #             api.put_wall_post content
  #           end
  #         rescue
  #         end
  #       end
  #     end
  #   end
  # end
  # after_create :push

  def statusable_v2
    statusable || Location.unscoped.find(statusable_id)
  end

  # The text a reader sees, without formatting.
  def visible_content
    CGI.unescapeHTML(ActionController::Base.helpers.strip_tags(content.to_s))
  end

  private

  def clean_content
    self.content = ActionController::Base.helpers.sanitize(content.to_s, tags: ALLOWED_TAGS, attributes: []).strip
  end

  def visible_content_within_limit
    return if visible_content.length <= MAX_VISIBLE_CHARACTERS

    errors.add(:content, "is too long (#{visible_content.length} characters, the maximum is #{MAX_VISIBLE_CHARACTERS})")
  end
end
