class NewsArticle < ApplicationRecord
  belongs_to :newsable, polymorphic: true
  belongs_to :location, foreign_key: "newsable_id"
  belongs_to :user, optional: true # stays when the account of its author is deleted
  belongs_to :category, optional: true

  extend FriendlyId
  friendly_id :title, use: [:slugged, :history]

  default_scope { order('created_at DESC') }

  validates :title, presence: true, length: { maximum: 100 }
  # News is written in the rich text editor.
  include RichTextContent
  MAX_VISIBLE_CHARACTERS = 1500

  has_attached_file :image, styles: {
    thumb: "50x50#", list: "320x200#"
  },
    :url => "/system/news_articles/images/:id/:style/:basename.:extension",
    :path => ":rails_root/public/system/news_articles/images/:id/:style/:basename.:extension",
    default_url: "http://placehold.it/50x50"

  validates_attachment_size :image, less_than: 5.megabytes

  validates_attachment_content_type :image, content_type: /\Aimage\/.*\Z/, message: "Please upload a valid image. Accepted types include jpg, png."
  include HasPhotos

  def self.ransackable_attributes(auth_object = nil)
    ["category_id", "content", "created_at", "id", "image_content_type", "image_file_name", "image_file_size", "image_updated_at", "latitude", "longitude", "newsable_id", "newsable_type", "slug", "title", "updated_at", "user_id"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["category", "location", "user"]
  end

  def geo_location
    if latitude.blank? || longitude.blank?
      { :lat => self.newsable.latitude, :long => self.newsable.longitude }
    else
      { :lat => latitude, :long => longitude }
    end
  end
end
