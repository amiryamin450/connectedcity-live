class City < ApplicationRecord
  include FriendlyId

  self.table_name = "maponics_subdivisions"

  has_many :districts
  has_many :neighborhoods, through: :districts
  has_many :sub_neighborhoods, through: :neighborhoods
  has_many :locations, -> { where(is_profile: false) }
  has_many :status_updates, -> { distinct }, through: :locations
  has_many :news_articles, -> { distinct }, through: :locations
  has_many :events, -> { distinct }, through: :locations
  has_many :coupons, -> { distinct }, through: :locations
  has_many :services, -> { distinct }, through: :locations
  has_many :products, -> { distinct }, through: :locations
  has_many :media_attachments, -> { distinct }, through: :locations
  has_many :blog_entries, -> { distinct }, through: :locations
  has_many :business_improvement_areas, through: :districts
  has_many :city_news_articles
  has_many :carousel_images, as: :carouselable

  belongs_to :province, foreign_key: "pruid", optional: true
  belongs_to :municipality

  default_scope { where(is_active: true).order(:csdname) }

  friendly_id :csdname, use: [:slugged]

  # Every city page needs its metro area, for its region and province.
  validates_presence_of :csdname, :municipality_id

  # The table wants the outline of a city. One that's added on the site has none: an empty shape, as MySQL keeps it.
  before_create { self.geom ||= [0, 1, 7, 0].pack('VCVV') }

  has_attached_file :home_page_image, styles: { thumb: "100x100>" },
                      default_url: DEFAULT_HOME_PAGE_IMAGE

  def self.ransackable_attributes(auth_object = nil)
    ["cdname", "cdtype", "cduid", "cmaname", "cmauid", "csdname", "csdtype", "geom", "id", "is_active", "municipality_id", "prname", "pruid", "relver", "sactype", "slug"]
  end

  def self.without_geom_column
    column_names - ["geom"]
  end

  def name
    csdname
  end

  def label
    "#{csdname} - #{csdtype}"
  end

  def title
    csdname
  end

  def wkt
    MaponicsSubdivision.select(%q{AsText(geom) as geom}).where(:id => id).map(&:geom).first
  end

  def access_link
    "#{municipality.access_link}/#{slug}"
  end
end
