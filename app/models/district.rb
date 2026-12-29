class District < ApplicationRecord
  include NameWithAddress

  belongs_to :city, optional: true # the check below has the clearer message
  # City only finds the active ones. Some old districts are in one that's switched off.
  belongs_to :any_city, -> { unscope(where: :is_active) }, class_name: 'City', foreign_key: :city_id, optional: true

  has_many :locations, -> { where(is_profile: false) }
  has_many :neighborhoods
  has_many :business_improvement_areas

  has_many :status_updates, -> { distinct }, through: :locations
  has_many :news_articles, -> { distinct }, through: :locations
  has_many :media_attachments, -> { distinct }, through: :locations
  has_many :events, -> { distinct }, through: :locations
  has_many :carousel_images, as: :carouselable
  has_many :city_news_articles

  has_many :coupons, -> { distinct }, through: :locations
  has_many :services, -> { distinct }, through: :locations
  has_many :products, -> { distinct }, through: :locations
  has_many :blog_entries, -> { distinct }, through: :locations

  extend FriendlyId
  friendly_id :address_choices, use: [:slugged, :history]

  has_attached_file :home_page_image, styles: {thumb: "100x100>", :cover => "1500>x429", :home_page => "1650" },
                    default_url: DEFAULT_HOME_PAGE_IMAGE

  validate :city_chosen
  # A district without a name gets its address with the name, but not before the form is right: the next try is sent to
  # the address it has now.
  after_validation { self.slug = slug_in_database if errors.any? }

  before_destroy :stop_unless_empty, prepend: true
  # Pages find a district by its address and keep it for an hour (cached_find_by_slug).
  after_commit { Rails.cache.delete(['find_by_slug/v1', 'District', slug]) }

  def self.ransackable_attributes(auth_object = nil)
    ["city_id", "created_at", "description", "home_page_image_content_type", "home_page_image_file_name", "home_page_image_file_size", "home_page_image_updated_at", "id", "name", "slug", "updated_at", "use_carousel"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["any_city"]
  end

  # For the admin pages: three old districts have no name.
  def admin_name
    name_in_database.presence || '(no name)'
  end

  # Its page on the site. Without a city that's active it has none, and a few small cities have no page themselves.
  def access_link
    "#{city.access_link}/#{slug}" if slug.present? && city&.municipality&.region
  end

  private

  # "Central" is in ten cities, so the address of a second one gets its city behind it.
  def address_choices
    [:name, [:name, -> { any_city&.name }]]
  end

  def should_generate_new_friendly_id?
    slug.blank? && name.present?
  end

  def city_chosen
    errors.add(:city, 'must be selected') if any_city.nil?
  end

  # The same name is fine in another city.
  def name_is_free
    return if errors.include?(:name) || city_id.nil? || !(name_changed? || city_id_changed?)

    errors.add(:name, 'is already used in this city') if District.where.not(id: id).exists?(name: name, city_id: city_id)
  end

  # Without its district, a neighbourhood's page is "not found" and a shopping area's page an error.
  def stop_unless_empty
    inside = { 'neighbourhood' => neighborhoods, 'business' => locations, 'profile' => Location.where(is_profile: true, district_id: id),
               'shopping area' => business_improvement_areas, 'city news article' => city_news_articles, 'new home community' => NewHomeCommunity.where(district_id: id),
               'rental property' => RentalProperty.where(district_id: id), 'real estate listing' => RealEstateListing.where(district_id: id) }
    counts = inside.transform_values(&:count).select { |_, count| count.positive? }
    return if counts.empty?

    # Two are enough to see that it's in use.
    list = counts.first(2).map { |what, count| "#{count.to_fs(:delimited)} #{what.pluralize(count)}" }.join(' and ')
    errors.add(:base, "#{name.presence || 'This district'} can't be deleted. It still has #{list}.")
    throw :abort
  end
end
