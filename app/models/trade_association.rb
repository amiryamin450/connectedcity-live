class TradeAssociation < ApplicationRecord
  extend FriendlyId

  belongs_to :city
  belongs_to :province

  has_many :status_updates, as: :statusable, dependent: :destroy
  has_many :news_articles, as: :newsable, dependent: :destroy
  has_and_belongs_to_many :locations, -> { not_private }
  has_many :location_status_updates, -> { distinct }, through: :locations, source: :status_updates
  has_many :location_events, -> { distinct }, through: :locations, source: :events

  accepts_nested_attributes_for :status_updates, allow_destroy: true
  accepts_nested_attributes_for :news_articles, allow_destroy: true

  friendly_id :name, use: [:slugged, :history]

  has_attached_file :home_page_image, :styles => { :thumb => "100x178" },
    url: "/system/ta/home_page_image/:id/:style/:basename.:extension",
    path: ":rails_root/public/system/ta/home_page_image/:id/:style/:basename.:extension",
    default_url: DEFAULT_HOME_PAGE_IMAGE

  has_attached_file :logo, :styles => { :thumb => "70x55", list: "240x141#", display: "270" },
    url: "/system/ta/logo/:id/:style/:basename.:extension",
    path: ":rails_root/public/system/ta/logo/:id/:style/:basename.:extension",
    default_url: "/system/logo_missing.png"

  validates_presence_of :city, :province, :name

  def district_id
    nil
  end

  def neighborhood_id
    nil
  end

  def latitude
    nil
  end

  def longitude
    nil
  end

  def city_id
    nil
  end

  def province_id
    nil
  end

  def vertical_markets
    nil
  end

  def vertical_market_categories
    nil
  end

  def vertical_market_location_ids
    vertical_market_slugs = [
      "business-associations",
      "trade-associations",
      "cultural-organizations",
      "community-organizations"
    ]

    self.locations.joins(:vertical_markets).where("vertical_markets.slug IN (?) ", vertical_market_slugs).pluck(:id)
  end

  def vertical_market_status_updates
    StatusUpdate.where(statusable_id: vertical_market_location_ids).order("created_at DESC")
  end

  def vertical_market_events
    Event.where(location_id: vertical_market_location_ids).order("created_at DESC")
  end

  def vertical_market_media_attachments
    MediaAttachment.where(attachable_id: vertical_market_location_ids).order("created_at DESC")
  end

  def vertical_market_news_articles
    NewsArticle.where(newsable_id: vertical_market_location_ids).order("created_at DESC")
  end

  def vertical_market_services
    Service.where(location_id: vertical_market_location_ids).order("created_at DESC")
  end

  def vertical_market_products
    Product.where(location_id: vertical_market_location_ids).order("created_at DESC")
  end

  def vertical_market_blog_entries
    BlogEntry.where(bloggable_id: vertical_market_location_ids).order("created_at DESC")
  end

  def vertical_market_coupons
    Coupon.where(location_id: vertical_market_location_ids).order("created_at DESC")
  end
end
