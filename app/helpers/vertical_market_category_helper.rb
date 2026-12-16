module VerticalMarketCategoryHelper

  def get_locations_by_type(category)
    case @arg_type
      when 'country'
        category.locations_by_country(@country)
      when 'province'
        category.locations_by_province(@province)
      when 'region'
        category.locations_by_region(@region)
      when 'community'
        category.locations_by_community(@community)
    end
  end


  # Business cards are cached one by one. The first card in a list that isn't cached yet loads what the cards show
  # (city, categories for the default logo, channels for the save button) for the whole list, instead of about
  # three queries per card; @location_cards, when a page sets it, holds all its lists' businesses. Sorted by id,
  # so `first` picks the same record as on an unloaded association.
  def preload_location_cards(locations)
    list = @location_cards || locations
    @preloaded_location_cards ||= {}.compare_by_identity
    return if @preloaded_location_cards[list]

    @preloaded_location_cards[list] = true
    records = list.to_a
    ActiveRecord::Associations::Preloader.new(records: records, associations: :city).call
    ActiveRecord::Associations::Preloader.new(records: records, associations: :vertical_market_categories, scope: VerticalMarketCategory.order(:id)).call
    ActiveRecord::Associations::Preloader.new(records: records, associations: :vertical_markets, scope: VerticalMarket.order(:id)).call
  end

  def get_location_image_url(location)
    if location&.logo.present?
      location&.logo.url
    elsif location&.vertical_market_categories&.any? && location&.vertical_market_categories.first&.default_logo.present?
      location&.vertical_market_categories.first&.default_logo.url
    else
       "/logos/original/missing.png"
    end
  end

  def get_address(sub_neighborhood, neighborhood, current_district)
    if sub_neighborhood
      sub_neighborhood.name
    elsif neighborhood
      neighborhood.name
    else
      current_district
    end
  end
end
