class VerticalMarketCategory < ApplicationRecord
  include NameWithAddress

  # The people of a city hall. The city hall forms and the channel pages find these categories by their name.
  CITY_HALL_STAFF = [
    'Mayor',
    'Deputy Major',
    'City Manager',
    'Deputy City Manager',
    'Chief Financial Officer',
    'Police Chief',
    'Fire Chief',
    'Director of Economic Development',
    'Director of City Planning',
    'Director of Public Works',
    'Chief Human Resources Officer',
    'Chief Legal Officer',
    'General Manager - Art, Culture & Community',
    'General Manager - Buildings, Development & Listings',
    'General Manager - Engineering Services',
    'Chief Communications Officer'
  ].freeze
  CITY_HALL_PEOPLE = [*CITY_HALL_STAFF, 'City Councillors', 'Parks & Recreation Commissioners'].freeze
  # The profiles' category is found by its name too.
  FIXED_NAMES = [*CITY_HALL_PEOPLE, 'ConnectedCitizen'].freeze
  # Real Estate Agents (where the import of businesses puts them) and Real Estate Brokers are found by their number.
  NEEDED_IDS = [99, 100].freeze

  paginates_per 15
  extend FriendlyId
  belongs_to :vertical_market, optional: true # the check below has the clearer message

  has_and_belongs_to_many :locations
  has_many :status_updates, -> { distinct },     through: :locations
  has_many :media_attachments, -> { distinct },  through: :locations
  has_many :coupons, -> { distinct },            through: :locations
  has_many :products, -> { distinct },           through: :locations
  has_many :services, -> { distinct },           through: :locations
  has_many :events, -> { distinct },             through: :locations
  has_many :news_articles, -> { distinct },      through: :locations
  has_many :blog_entries, -> { distinct },       through: :locations

  friendly_id :name, use: [:slugged, :history]

  has_attached_file :default_logo, :styles => {:thumb => "70x55", :list => "168x80"},
    :url => "/system/category/:id/:style/:basename.:extension",
    :path => ":rails_root/public/system/category/:id/:style/:basename.:extension"

  validates_attachment_size :default_logo, :less_than => 5.megabytes
  validates_attachment_content_type :default_logo, :content_type => ['image/jpeg', 'image/png', 'image/gif'], :message => 'must be a JPG, PNG or GIF picture'

  validates :vertical_market, presence: { message: 'must be selected' }
  validate :fixed_name_stays, if: :name_changed?, on: :update

  before_destroy :stop_unless_empty, prepend: true

  def self.ransackable_attributes(auth_object = nil)
    ["created_at", "default_logo_content_type", "default_logo_file_name", "default_logo_file_size", "default_logo_updated_at", "description", "id", "name", "search_term", "slug", "updated_at", "vertical_market_id"]
  end

  # Businesses and profiles in each of these categories: { id => number }. The association may leave some out.
  def self.location_counts(ids)
    Location.joins(:vertical_market_categories).where(vertical_market_categories: { id: ids }).group('vertical_market_categories.id').count
  end

  def fixed_name?
    FIXED_NAMES.include?(name_in_database)
  end

  def needed_by_site?
    fixed_name? || slug == 'municipal-government-and-agencies' || NEEDED_IDS.include?(id)
  end

  def get_locations(city = nil, district = nil, neighborhood = nil, options={})
    result = locations.order("logo_updated_at DESC").order("name ASC").limit(20)
    result = result.where('locations.city_id = 5915022')
    result = result.where('locations.district_id = ?', district.id) if district.present?
    result = result.where('locations.neighborhood_id = ?', neighborhood.id) if neighborhood.present?
    result
  end

  def get_locations_paged(municipality = nil, city = nil, district = nil, neighborhood = nil, sub_neighborhood = nil, page = 0)
    result = locations.order(Arel.sql("IF(logo_file_name IS NULL, 0, 1) DESC")).order("updated_at DESC").order("name ASC")
    result = result.where('locations.municipality_id = ?', municipality.id) if municipality.present?
    result = result.where('locations.city_id = ?', city.id) if city.present?

    result = result.where('locations.district_id = ?', district.id) if district.present?
    result = result.where('locations.neighborhood_id = ?', neighborhood.id) if neighborhood.present?
    result = result.where('locations.sub_neighborhood_id = ?', sub_neighborhood.id) if sub_neighborhood.present?

    result.page(page).per(DEFAULT_PER_PAGE)
  end

  def get_auto_listings_paged(make, municipality = nil, city = nil, page = 1, district = nil, neighborhood = nil, sub_neighborhood = nil)
    AutomotiveListing.where(make: make).available_in(municipality, city, municipality, district, neighborhood, sub_neighborhood).page(page).per(DEFAULT_PER_PAGE)
  end

  private

  def fixed_name_stays
    errors.add(:name, "can't be changed: the site finds this category by its name") if fixed_name?
  end

  def stop_unless_empty
    businesses = self.class.location_counts(id).values.sum
    return if businesses.zero? && !needed_by_site?

    reason = needed_by_site? ? "The site's own pages need it." : "It still has #{businesses} #{'business'.pluralize(businesses)}. Please give #{businesses == 1 ? 'it' : 'them'} another category first."
    errors.add(:base, "#{name} can't be deleted. #{reason}")
    throw :abort
  end
end
