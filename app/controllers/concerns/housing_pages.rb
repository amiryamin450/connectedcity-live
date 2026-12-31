# What the pages of real estate listings, rental properties, their units, new home communities, new homes and cars share.
module HousingPages
  extend ActiveSupport::Concern

  included do
    layout 'application_v_2'
  end

  private

  # The way to the business: its area, channel and category, as far as it has them. The page adds its own name.
  def add_business_breadcrumbs
    add_breadcrumb 'Home', root_path

    # A few small cities are in no metro area and have no page.
    if @location.city&.municipality&.region&.province
      places = [@location.city, @location.district, @location.neighborhood, @location.sub_neighborhood]
      places.take_while(&:present?).each { |place| add_breadcrumb place.name, place.access_link }
    end

    category = @location.vertical_market_categories.first
    if (channel = category&.vertical_market)
      channels = [*channel.ancestors, channel]
      channels.each.with_index(1) do |market, depth|
        add_breadcrumb market.name, "#{@location.area_path}/channel/#{channels.first(depth).map(&:slug).join('/')}"
      end
      add_breadcrumb category.name, "#{@location.area_path}/category/#{category.slug}"
    end

    add_breadcrumb @location.broker.name, location_path(@location.broker) if @location.broker
    add_breadcrumb @location.name, location_path(@location)
  end
end
