module ApplicationHelper
  POST_PAGES = %w[
    status_updates news_articles blog_entries events products services coupons employment_listings media_attachments
    real_estate_listings rental_properties rental_units new_home_communities new_homes location_menus automotive_listings
  ].freeze

  # The business or profile whose posts are listed, written or shown on this page. The layout links back to it above and
  # below these pages (Gary, 2026-12-27).
  def business_of_posts
    @location if POST_PAGES.include?(controller_name)
  end

  # The city or metro at the start of the path on provincial and federal pages. A few small places have no page to open.
  def place_in_path
    place = @city || @municipality
    return link_to('Vancouver', city_landing_path) if place.nil?

    region = (@municipality || @city.municipality)&.region
    region&.province ? link_to(place.name, place.access_link) : place.name
  end

  def alert_color(type)
    case type.to_sym
    when :error
      "danger"
    when :notice
      "info"
    when :alert
      "warning"
    else
      type.to_s
    end
  end

  def get_current_district
    @sub_neigborhood || @neighborhood || @district || @city || @municipality
  end

  def nav_item_url(item)
    market = item.slug == 'civic-news' ? 'news' : item.slug
    # These links can't be built with a part missing: short district addresses have no city in them (use the
    # district's), and some businesses' neighbourhoods are in no district (go up to the city instead) or have a district
    # but no city (no area then).
    city_slug = params[:city_slug] || @district&.city&.slug || @city&.slug
    location_district = @location&.district if @location&.city
    if params[:sub_neighborhood_slug] || (@location&.sub_neighborhood && location_district)
      if params[:sub_neighborhood_slug]
        city_district_nbh_sub_guide_path(params[:city_slug], @district_slug, params[:neighborhood_slug], params[:sub_neighborhood_slug], market)
      else
        city_district_nbh_sub_guide_path(@location&.city&.slug, @location&.district&.slug, @location&.neighborhood&.slug, @location&.sub_neighborhood&.slug, market)
      end
    elsif params[:neighborhood_slug] || (@location&.neighborhood && location_district)
      if params[:neighborhood_slug]
        city_district_neighborhood_guide_path(params[:city_slug], @district_slug, params[:neighborhood_slug], market)
      else
        city_district_neighborhood_guide_path(@location&.city&.slug, @location&.district&.slug, @location&.neighborhood&.slug, market)
      end
    elsif @district_slug || location_district
      if @district_slug
        city_district_guide_path(city_slug, @district_slug, market)
      else
        city_district_guide_path(@location&.city&.slug, @location&.district&.slug, market)
      end
    elsif params[:city_slug] || @location&.city
      city_guide_path(params[:city_slug] || @location&.city&.slug, market)
    elsif params[:municipality_slug] || @location&.municipality
      municipality_guide_path(params[:municipality_slug] || @location&.municipality&.slug, market)
    else
      city_guide_path('vancouver', market)
    end
  end

  def nav_item_child_url(child, parent)
    # As in nav_item_url: a district's city when the address has none, and the city when the neighbourhood has no district.
    city_slug = params[:city_slug] || @district&.city&.slug || @city&.slug
    location_district = @location&.district if @location&.city
    if params[:sub_neighborhood_slug] || (@location&.sub_neighborhood && location_district)
      if params[:sub_neighborhood_slug]
        city_district_nbh_sub_sub_market_guide_path(params[:city_slug], @district_slug, params[:neighborhood_slug], params[:sub_neighborhood_slug], parent.slug, child.slug)
      else
        city_district_nbh_sub_sub_market_guide_path(@location&.city&.slug, @location&.district&.slug, @location&.neighborhood&.slug, @location&.sub_neighborhood&.slug, parent.slug, child.slug)
      end
    elsif params[:neighborhood_slug] || (@location&.neighborhood && location_district)
      if params[:neighborhood_slug]
        city_district_neighborhood_sub_market_guide_path(params[:city_slug], @district_slug, params[:neighborhood_slug], parent.slug, child.slug)
      else
        city_district_neighborhood_sub_market_guide_path(@location&.city&.slug, @location&.district&.slug, @location&.neighborhood&.slug, parent.slug, child.slug)
      end
    elsif @district_slug || location_district
      if @district_slug
        city_district_sub_market_guide_path(city_slug, @district_slug, parent.slug, child.slug)
      else
        city_district_sub_market_guide_path(@location&.city&.slug, @location&.district&.slug, parent.slug, child.slug)
      end
    elsif params[:city_slug] || @location&.city
        city_sub_market_guide_path(params[:city_slug] || @location&.city.slug, parent.slug, child.slug)
    elsif params[:municipality_slug] || @location&.municipality
        municipality_sub_market_guide_path(params[:municipality_slug] || @location&.municipality&.slug, parent.slug, child.slug)
    else
      city_sub_market_guide_path('vancouver', parent.slug, child.slug)
    end
  end

  def search_url
    @district_slug = params[:district_slug] || params[:district_route]
    # Short district addresses (/vancouver-westside/business/..., /vancouver/vancouver-westside) have no city in them;
    # the search link then uses the district's city, as the link can't be built without one.
    city_slug = params[:city_slug] || @district&.city&.slug || @city&.slug
    @url = if params[:sub_neighborhood_slug]
        @url = city_district_nbh_sub_search_path(city_slug, @district_slug, params[:neighborhood_slug], params[:sub_neighborhood_slug])
      elsif params[:neighborhood_slug]
        @url = city_district_nbh_search_path(city_slug, @district_slug, params[:neighborhood_slug])
      elsif @district_slug
        @url = city_district_search_path(city_slug, @district_slug)
      elsif params[:city_slug]
        @url = city_search_path(params[:city_slug])
      elsif params[:municipality_slug]
        @url = municipality_search_path(params[:municipality_slug])
      else
        @url = "#{@base_path}search"
      end
  end

  def map_locations_data locations
    locations.map do |m|
      {
        name: m.name,
        url: m.respond_to?(:location) ? url_for([m.location, m]) : url_for(m),
        latitude: m.latitude,
        longitude: m.longitude,
        thumb: m.logo.file? ? m.logo.url(:bia_display) : nil
      }
    end.to_json
  end
end
