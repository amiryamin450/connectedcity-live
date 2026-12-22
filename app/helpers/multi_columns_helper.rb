# The card lists in layouts/application_v_2/_multi_columns (Market Updates, videos, news, events, services,
# products, blogs and coupons), shown on the city, metro, district, neighbourhood, business area and trade
# association pages. Every card also pre-renders a pop-up with its business's details
# (locations/_location_information), which took about six queries per card. This loads the businesses and those
# details for all the lists at once, in a few queries.
module MultiColumnsHelper
  # How each kind of card reaches its business.
  CARD_LOCATIONS = {
    'StatusUpdate' => [:statusable], 'MediaAttachment' => [:attachable, :location], 'NewsArticle' => [:newsable],
    'BlogEntry' => [:bloggable], 'Event' => [:location], 'Service' => [:location], 'Product' => [:location],
    'Coupon' => [:location]
  }.freeze
  # What the cards and pop-ups show about a business (channels and categories are loaded separately, sorted).
  LOCATION_DETAILS = %i[operating_hours business_improvement_area].freeze

  def preload_multi_columns
    lists = [@status_updates, @media_attachments, @news, @news_articles, @events, @services, @products, @blog_entries, @coupons]
    cards = lists.compact.flat_map(&:to_a) # loads each list once; the partial then reuses the loaded records
    locations = cards.group_by(&:class).flat_map do |klass, records|
      associations = CARD_LOCATIONS.fetch(klass.name, [])
      preload_associations(records, associations)
      preload_associations(records, :videos, Video.order(:id)) if klass.name == 'MediaAttachment'
      records.flat_map { |record| associations.map { |name| record.association(name).target } }
    end
    # Managers are only checked for signed-in visitors (edit, claim and release buttons).
    details = user_signed_in? ? LOCATION_DETAILS + [:users] : LOCATION_DETAILS
    locations = locations.grep(Location)
    preload_associations(locations, details)
    # Sorted by id, so `first` picks the same record as on an unloaded association.
    preload_associations(locations, :vertical_markets, VerticalMarket.order(:id))
    preload_associations(locations, :vertical_market_categories, VerticalMarketCategory.order(:id))
    preload_photos(cards) # PostPhotosHelper: the extra photos in the pop-ups
  end

  private

  def preload_associations(records, associations, scope = nil)
    return if records.empty?

    ActiveRecord::Associations::Preloader.new(records: records, associations: associations, scope: scope).call
  end
end
