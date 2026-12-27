class ApplicationController < ActionController::Base
  protect_from_forgery
  include PageCaching

  before_action :set_up
  before_action :close_private_profile

  def user_has_favorite?(location_id)
    @favorites.find {|f| f['location_id'] == location_id }
  end

  helper_method :user_has_favorite?

  rescue_from CanCan::AccessDenied do |exception|
    redirect_to root_path, :alert => exception.message
  end

  protected

  def authenticate_user
    if user_signed_in?
      authenticate_user!
    else
      respond_to do |format|
        format.html { redirect_to new_user_session_path }
        format.json
      end
    end
  end

  def set_up
    @favorites = []
    if user_signed_in?
      @favorites = current_user.favorites.all
      if current_user.cart_id.nil?
        c = Cart.create()
        c.user_id = current_user.id
        c.save
        current_user.cart_id = c.id
        current_user.save
        @cart = c
      else
        @cart = current_user.cart
      end
    end

    init_category_values

    @city = cached_find_by_slug(City, params[:city_slug]) ||
            Rails.cache.fetch('city/5915022/v1', expires_in: 1.hour) { City.find(5915022) }
    @sidebar_class = if cookies[:sidebar_class].present?
                        cookies[:sidebar_class]
                      else
                        'menu-min'
                      end

    if request.fullpath == "/"
      cookies.delete(:base_path)
      cookies.delete(:district_route)
    end
    if params[:city_slug]
      if request.fullpath == "/#{params[:city_slug]}"
        cookies.delete(:base_path)
        cookies.delete(:district_route)
      end
    end

    #TODO: This needs to be cleaned up as it is far too complex
    #the line below previously had: !request.fullpath.include? "guide"
    #this was causing the navigation for listings at the neighbourhood level to break
    # - Don Marges, March 22, 2017
    # Brian NUS - don't know what it does for, so just overwride some line to prevent issue
    @base_path = if params[:district_route].present? and params[:neighborhood].present? and request.fullpath.include? "guide"
                    cookies[:base_path] = "/#{params[:district_route]}/#{params[:neighborhood]}/"
                    cookies[:district_route] = params[:district_route]
                    @district = District.find_by_id(params[:district_route])
                    @district = District.find_by_slug(params[:district_route]) if @district.blank?
                    @neighborhood = Neighborhood.find(params[:neighborhood])
                    "/#{params[:district_route]}/#{params[:neighborhood]}/"
                  elsif request.fullpath.include? "sitemap.xml"

                  elsif params[:district_route].present?
                    cookies[:base_path] = "/#{params[:district_route]}/#{params[:neighborhood]}/"
                    cookies[:district_route] = params[:district_route]
                    @district = District.find_by_id(params[:district_route])
                    @district = District.find_by_slug(params[:district_route]) if @district.blank?
                    cookies[:base_path] = "/#{params[:district_route]}/"
                    "/#{params[:district_route]}/"
                  elsif cookies[:base_path].present? and params['action'] != 'guide'
                    @district = District.find_by_id(cookies[:district_route])
                    @district = District.find_by_slug(cookies[:district_route]) if @district.blank?
                    cookies[:base_path]
                  else
                    cookies.delete(:base_path)
                    cookies.delete(:district_route)
                    root_path
                  end

  end

  # Everything under a private profile's address (/citizen/<slug>/blog, …) is closed like the profile itself.
  def close_private_profile
    return if params[:location_id].blank?

    authorize_profile(Location.unscoped.friendly.find(params[:location_id].to_s))
  rescue ActiveRecord::RecordNotFound
    # Not a business or profile: the page itself decides what to do.
  end

  # A private profile is only for its owner and admins (Ability). Visitors sign in first: it could be the owner.
  def authorize_profile(location)
    return unless location.private_profile?

    authenticate_user!
    authorize! :read, location, message: 'This profile is private.'
  end

  def init_category_values
    category_news
    # The category menu is the same on every page and rarely changes. Load it in two queries
    # and keep it cached, instead of two queries per menu item on every page.
    @results, @menu_children = Rails.cache.fetch('nav_menu/v1', expires_in: 1.hour) do
      [VerticalMarket.order(:name).at_depth(0).to_a, VerticalMarket.at_depth(1).to_a.group_by(&:parent_id)]
    end
    @vertical_market_news = @results.select{|i| i.slug === 'civic-news'}.first
    @vertical_market_members = @results.select{|i| i.slug === 'members'}.first
    @vertical_markets_all = @results.reject{|i| ['civic-news', 'employment-opportunities', 'classifieds', 'members'].include?(i.slug)}
  end

  # An area (municipality, city, district or neighbourhood) by its slug. Most pages look one up, crawlers go
  # through thousands of pages in the same areas, and areas rarely change, so they're cached for an hour.
  def cached_find_by_slug(model, slug)
    return if slug.blank?

    Rails.cache.fetch(['find_by_slug/v1', model.name, slug.to_s], expires_in: 1.hour, skip_nil: true) { model.find_by_slug(slug) }
  end
  helper_method :cached_find_by_slug

  # Until January 2023 the address of a channel or category in a district started with the district, and search engines
  # still visit those: /vancouver-westside/kitsilano/category/bakeries is now /vancouver/vancouver-westside/kitsilano/….
  def put_city_first
    return if params[:city_slug].blank? || cached_find_by_slug(City, params[:city_slug])

    city = cached_find_by_slug(District, params[:city_slug])&.city
    redirect_to "/#{city.slug}#{request.fullpath}", status: :moved_permanently if city
  end

  # For an address with a neighbourhood's name that isn't the address of its page: on to that page, or "not found".
  def redirect_to_neighborhood(slug)
    page = Neighborhood.find_by_slug(slug)&.access_link
    raise ActiveRecord::RecordNotFound if page.nil? || page == request.path

    redirect_to page, status: :moved_permanently
  end

  def apply_order(relation, direction: "desc", column: "created_at")
    relation.reorder("#{column} #{direction}")
  end

  private

  def set_region

  end

  def set_subregion
    # if params[:sub_region].present?
    #   @sub_region = @region.sub_regions.find(params[:sub_region])
    #   @page_title_part = @sub_region.name
    #   add_breadcrumb @sub_region.name, subregion_guide_path(@sub_region)
    # end
  end

  def set_city
    # if params[:city].present?
    #   @city = @sub_region.cities.find(params[:city])
    #   @page_title_part = @city.name
    #   add_breadcrumb @city.name, city_guide_path(@sub_region, @city)
    # end
  end

  def set_district
    # if params[:district_route].present?
    #   @district = District.find(params[:district_route])
    #   @page_title_part = @district.name
    #   add_breadcrumb @district.name, district_path(@district)
    # end
  end

  def set_neighborhood
    if params[:neighborhood].present?
      @neighborhood = Neighborhood.find(params[:neighborhood])
    end
  end

  def set_location_dependent_vertical_market_crumbs
    @vertical_market = @location.vertical_market_categories.first.vertical_market
    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, @base_path
    add_breadcrumb @vertical_market.name, "#{@base_path}guide/#{@vertical_market.slug}"
    # add_breadcrumb @location.vertical_market_categories.first.name, "#{@base_path}category/#{@location.vertical_market_categories.first.slug}"
    add_breadcrumb @location.broker.name, "#{@base_path}business/#{@location.broker.slug}" if @location.broker.present?
    add_breadcrumb @location.name, location_path(@location)
  end

  def category_news
    names = [
      'City Council',
      'Fire & Emergency',
      'Home, Property & Development',
      'Law Enforcement',
      'Parks Recreation & Culture',
      'People & Programs',
      'Streets & Transportation'
    ]
    @categories_news = Category.where(name: names)
  end

  def search_community
    @status_updates = @status_updates.ransack(title_or_content_cont: params[:search]).result if @status_updates.present?

    @news = @news.ransack(title_or_content_cont: params[:search]).result if @news.present?

    @events = @events.ransack(name_or_description_cont: params[:search]).result if @events.present?

    @media_attachments = @media_attachments.ransack(title_or_description_cont: params[:search]).result if @media_attachments.present?

    @blog_entries = @blog_entries.ransack(title_or_content_cont: params[:search]).result if @blog_entries.present?

    @products = @products.ransack(name_or_sku_or_description_cont: params[:search]).result if @products.present?

    @coupons = @coupons.ransack(name_or_description_cont: params[:search]).result if @coupons.present?

    @services = @services.ransack(name_or_description_cont: params[:search]).result if @services.present?
  end

  def filter_community
    vertical_market = VerticalMarket.find(params[:market_id])

    status_update_ids = vertical_market.get_status_updates(@municipality, @city, @district, @neighborhood, @sub_neigborhood, true).map(&:id)
    @status_updates = @status_updates.where(id: status_update_ids) if @status_updates.present?

    new_ids = vertical_market.get_news_articles_municipality(@municipality, @city, @district, @neighborhood, @sub_neigborhood).map(&:id)
    @news = @news.where(id: new_ids) if @news.present?

    event_ids = vertical_market.get_events_municipality(@municipality, @city, @district, @neighborhood, @sub_neigborhood).map(&:id)
    @events = @events.where(id: event_ids) if @events.present?

    media_ids = vertical_market.get_media_attachments_municipality(@municipality, @city, @district, @neighborhood, @sub_neigborhood).map(&:id)
    @media_attachments = @media_attachments.where(id: media_ids) if @media_attachments.present?

    blog_entry_ids = vertical_market.get_blog_entries(@municipality, @city, @district, @neighborhood, @sub_neigborhood).map(&:id)
    @blog_entries = @blog_entries.where(id: blog_entry_ids) if @blog_entries.present?

    product_ids = vertical_market.get_products(@municipality, @city, @district, @neighborhood, @sub_neigborhood).map(&:id)
    @products = @products.where(id: product_ids) if @products.present?

    coupon_ids = vertical_market.get_coupons(@municipality, @city, @district, @neighborhood, @sub_neigborhood).map(&:id)
    @coupons = @coupons.where(id: coupon_ids) if @coupons.present?

    service_ids = vertical_market.get_services(@municipality, @city, @district, @neighborhood, @sub_neigborhood).map(&:id)
    @services = @services.where(id: service_ids) if @services.present?
  end

end
