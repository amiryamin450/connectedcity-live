class Event < ApplicationRecord
  belongs_to :location
  belongs_to :category, optional: true

  extend FriendlyId
  friendly_id :name, use: [:slugged, :history]

  default_scope { where("ends_at > ?", Time.now) }

  scope :store_event, -> {
    where("ends_at > ?", Time.now - 180.days)
  }
  validates_presence_of :ends_at, :starts_at
  # Events stop showing once they end, so one that ends before it starts would never be seen.
  validates :ends_at, comparison: { greater_than: :starts_at, message: 'must be after the start time' }, if: -> { starts_at && ends_at }
  validates :name, presence: true, length: { maximum: 100 }
  validates :description, presence: true, length: { maximum: 3000 }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }, length: { maximum: 255 }
  # The website is a link on the event's page, where "javascript:..." would run as a script.
  validates :url, format: { with: %r{\Ahttps?://}i, message: 'must start with http:// or https://', allow_blank: true }

  has_attached_file :image, styles: { thumb: "150x150#", list: "320x200#"},
                    :url => "/system/event/images/:id/:style/:basename.:extension",
                    :path => ":rails_root/public/system/event/images/:id/:style/:basename.:extension"

  validates_attachment_content_type :image, :content_type => ["image/jpg", "image/jpeg", "image/png", "image/gif"]
  include HasPhotos

  def self.ransackable_attributes(auth_object = nil)
    ["category_id", "created_at", "description", "email", "ends_at", "id", "image_content_type", "image_file_name", "image_file_size", "image_updated_at", "latitude", "location_id", "longitude", "name", "slug", "starts_at", "updated_at", "url"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["category", "location"]
  end

  def geo_location
    if latitude.blank? || longitude.blank?
      {:lat => self.location.latitude, :long => self.location.longitude}
    else
      {:lat => latitude, :long => longitude}
    end
  end
end
