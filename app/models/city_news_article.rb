# News about the city, written by the site's admins. Only Vancouver has any.
class CityNewsArticle < ApplicationRecord
  extend FriendlyId

  belongs_to :city_news_category
  belongs_to :city, default: -> { City.find(5915022) }
  belongs_to :district, optional: true
  belongs_to :neighborhood, optional: true

  friendly_id :title, use: [:slugged, :history]

  # Written in the rich text editor. The old articles also have links, headings and pictures in their texts.
  include RichTextContent
  MAX_VISIBLE_CHARACTERS = 10_000
  ALLOWED_TAGS = (RichTextContent::ALLOWED_TAGS + %w[a h1 h2 h3 h4 h5 h6 img]).freeze
  ALLOWED_ATTRIBUTES = %w[href target rel src alt width height].freeze

  has_attached_file :image, styles: { thumb: "150x150", display: "640" },
                    url: "/system/city_news_articles/images/:id/:style/:basename.:extension",
                    path: ":rails_root/public/system/city_news_articles/images/:id/:style/:basename.:extension"

  validates_attachment_content_type :image, content_type: %w[image/jpeg image/png image/gif], message: 'must be a picture (JPG, PNG or GIF)'
  validates_attachment_size :image, less_than: 5.megabytes

  # A neighbourhood is part of one district, so it decides.
  before_validation { self.district = neighborhood.district if neighborhood }

  validates :title, presence: true, length: { maximum: 150 }
  validates :title, :content, western_letters: true
end
