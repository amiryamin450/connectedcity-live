class LocationsController < ApplicationController

  before_action :set_location, only: [:connect_stripe, :disconnect_stripe, :connected_advertiser, :update, :destroy, :claim, :update_status]
  load_and_authorize_resource :location, find_by: :slug

  skip_load_and_authorize_resource :location, only: [:show, :edit, :update, :edit_citizen, :show_citizen]

  before_action :check_claim_business, only: [:claim, :claim_process]
  before_action :authorize_editing, only: [:edit, :update, :edit_citizen, :connect_stripe, :disconnect_stripe]
  around_action :answer_claim_once, only: [:approve_claim, :reject_claim]
  before_action :check_active_location?, only: [:show, :show_citizen]
  before_action :profiles_for_members_only, only: [:show, :show_citizen]
  before_action :remember_return_to, only: :show
  before_action :admin_breadcrumbs, only: [:index, :new, :create, :pending_claims, :import, :do_import]
  caches_page_for_visitors :show

  PER_PAGE = 20
  # Deleting 100 selected businesses takes about 26 seconds, and Heroku stops a page after 30.
  BUSINESS_PER_PAGE = 50

  layout 'application_v_2'

  def index
    @search = business_search
    businesses = sorted_businesses(@search).includes(:any_city, :district, :neighborhood, vertical_market_categories: :vertical_market)

    @locations = businesses.page(params[:page].to_s).per(BUSINESS_PER_PAGE)
    # The last page is gone when all businesses on it were deleted.
    @locations = @locations.page(@locations.total_pages).per(BUSINESS_PER_PAGE) if @locations.out_of_range?
    @vertical_market_names = VerticalMarket.pluck(:id, :name).to_h
  end

  def show
    @location = Location.unscoped.includes(:location_images).friendly.find(params[:id])
    @location_menus = Location.unscoped.includes(:location_menus).friendly.find(params[:id])

    # because we have two sources for the location carousel images (cover photo and location images),
    # get them into one collection for ease of display
    @location_carousel_images = @location.location_images.collect{ |li| li.image }
    @location_carousel_images.unshift(@location.cover_photo) if @location.cover_photo.exists?

    @location_menu_images = @location_menus.location_menus.collect{ |location_menu| location_menu.image }

    @is_location_normal = @location.hall_id.blank? && @location.councillor_id.blank? && @location.commissioner_id.blank?
    @is_municipality = !@is_location_normal || @location.slug === 'city-of-vancouver'
    if (@is_location_normal)
      lproducts = @location.products
      @status_updates = @location.status_updates.page(params[:status_page]).per(7)
      @articles = @location.news_articles.page(params[:article_page]).per(5)
      @blog_entries = @location.blog_entries.page(params[:blog_page]).per(5)
      @products = lproducts.order('created_at DESC').limit(20)
      @services = @location.services.page(params[:service_page]).per(12)
      @coupons = @location.coupons.page(params[:coupon_page]).per(12)
      @media_attachments = @location.media_attachments.order('created_at DESC').limit(20)
      @events = @location.events.page(params[:event_page]).per(12)
      @listings = @location.real_estate_listings.page(params[:listing_page]).per(12)
      @auto_listings = @location.automotive_listings.includes(:sub_images).order(id: :desc).page(params[:auto_listing_page]).per(12) if @location.vertical_market_categories.exists?(40)

      @rental_properties = @location.rental_properties.page(params[:rental_page]).per(12) if @location.vertical_market_categories.exists?(101)
      @new_home_communities = @location.new_home_communities.page(params[:communities_page]).per(12) if @location.vertical_market_categories.exists?(102)

      # TODO - should only happen if user is logged in and can post a status update
      @status_update = @location.status_updates.build
      @status_update.social_profile_ids = @location.social_profiles.pluck(:id).map(&:to_s)
      category_ids = lproducts.group_by { |a| a.category_id.itself }.keys
      category_ids.delete_at(category_ids.index(0)) if category_ids.include?(0)
      @categories = Category.where(id: category_ids).order(:name)
      @category_id = 'all'
    else
      @media_attachments = @location.media_attachments.order('created_at DESC').limit(PER_PAGE)
      @status_updates = @location.status_updates.where(statusable_type: 'Location').limit(PER_PAGE).order('created_at DESC')
      @articles = @location.news_articles.limit(PER_PAGE).order('created_at DESC')
      @events = @location.events.order(:starts_at).limit(PER_PAGE).order('created_at DESC')
    end

    @vertical_market = @location.vertical_market_categories.first.vertical_market if @location.vertical_market_categories.size > 0
    if [164, 174].include?(@vertical_market&.id)
      names = @vertical_market.id === 164 ? 'Provincial Updates' : 'Federal Updates'
      @categories_news = Category.where(name: names)
    end



    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
    add_breadcrumb @location.district.name, district_guide_path(@location.district.name) if @location.district
    add_breadcrumb @location.neighborhood.name if @location.neighborhood
    add_breadcrumb @location.sub_neighborhood.name if @location.sub_neighborhood

    @vertical_market&.ancestors&.each do |ancestor|
      add_breadcrumb ancestor.name, "#{@base_path}guide/#{ancestor.slug}"
    end

    add_breadcrumb @vertical_market.name, "#{@base_path}guide/#{@vertical_market.slug}" if @vertical_market

    add_breadcrumb @location.broker.name, "#{@base_path}business/#{@location.broker.slug}" if @location.broker.present?
    add_breadcrumb @location.name
    respond_to do |format|
      format.html {render layout: "application_v_2"}
      format.json { render json:  @location.location_images.map{|file| file.to_jq_upload }.to_json(include: :location_images)  }
    end
  end

  def show_citizen
    @location = Location.unscoped.includes(:location_images).friendly.find(params[:id])
    @location_menus = Location.unscoped.includes(:location_menus).friendly.find(params[:id])

    # because we have two sources for the location carousel images (cover photo and location images),
    # get them into one collection for ease of display
    @location_carousel_images = @location.location_images.collect{ |li| li.image }
    @location_carousel_images.unshift(@location.cover_photo) if @location.cover_photo.exists?

    @location_menu_images = @location_menus.location_menus.collect{ |location_menu| location_menu.image }

    @is_location_normal = @location.hall_id.blank? && @location.councillor_id.blank? && @location.commissioner_id.blank?
    @is_municipality = !@is_location_normal || @location.slug === 'city-of-vancouver'
    if (@is_location_normal)
      lproducts = @location.products
      @status_updates = @location.status_updates.page(params[:status_page]).per(7)
      @articles = @location.news_articles.page(params[:article_page]).per(5)
      @blog_entries = @location.blog_entries.page(params[:blog_page]).per(5)
      @products = lproducts.order('created_at DESC').limit(20)
      @services = @location.services.page(params[:service_page]).per(12)
      @coupons = @location.coupons.page(params[:coupon_page]).per(12)
      @media_attachments = @location.media_attachments.order('created_at DESC').limit(20)
      @events = @location.events.page(params[:event_page]).per(12)
      @listings = @location.real_estate_listings.page(params[:listing_page]).per(12)
      @auto_listings = @location.automotive_listings.includes(:sub_images).order(id: :desc).page(params[:auto_listing_page]).per(12) if @location.vertical_market_categories.exists?(40)

      @rental_properties = @location.rental_properties.page(params[:rental_page]).per(12) if @location.vertical_market_categories.exists?(101)
      @new_home_communities = @location.new_home_communities.page(params[:communities_page]).per(12) if @location.vertical_market_categories.exists?(102)

      # TODO - should only happen if user is logged in and can post a status update
      @status_update = @location.status_updates.build
      @status_update.social_profile_ids = @location.social_profiles.pluck(:id).map(&:to_s)
      category_ids = lproducts.group_by { |a| a.category_id.itself }.keys
      category_ids.delete_at(category_ids.index(0)) if category_ids.include?(0)
      @categories = Category.where(id: category_ids).order(:name)
      @category_id = 'all'
    else
      @media_attachments = @location.media_attachments.order('created_at DESC').limit(PER_PAGE)
      @status_updates = @location.status_updates.where(statusable_type: 'Location').limit(PER_PAGE).order('created_at DESC')
      @articles = @location.news_articles.limit(PER_PAGE).order('created_at DESC')
      @events = @location.events.order(:starts_at).limit(PER_PAGE).order('created_at DESC')
    end

    @vertical_market = @location.vertical_market_categories.first.vertical_market if @location.vertical_market_categories.size > 0
    if [164, 174].include?(@vertical_market&.id)
      names = @vertical_market.id === 164 ? 'Provincial Updates' : 'Federal Updates'
      @categories_news = Category.where(name: names)
    end

    cookies[:return_to] = "#{@base_path}business/#{@location.slug}"

    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
    add_breadcrumb @location.district.name, district_guide_path(@location.district.name) if @location.district
    add_breadcrumb @location.neighborhood.name if @location.neighborhood
    add_breadcrumb @location.sub_neighborhood.name if @location.sub_neighborhood

    @vertical_market&.ancestors&.each do |ancestor|
      add_breadcrumb ancestor.name, "#{@base_path}guide/#{ancestor.slug}"
    end

    add_breadcrumb @vertical_market.name, "#{@base_path}guide/#{@vertical_market.slug}" if @vertical_market

    add_breadcrumb @location.broker.name, "#{@base_path}business/#{@location.broker.slug}" if @location.broker.present?
    add_breadcrumb @location.name
    respond_to do |format|
      format.html {render :show, layout: "application_v_2" }
      format.json { render json:  @location.location_images.map{|file| file.to_jq_upload }.to_json(include: :location_images)  }
    end
  end

  # GET /locations/new
  # GET /locations/new.json
  def new
    if (params[:broker_id].present? )
      @location = Location.find(params[:broker_id]).agents.new
      @vertical_market_categories = categories_for_new_business
    elsif params[:hall_id].present?
      @location = Location.find(params[:hall_id]).city_halls.new
      @vertical_market_categories = VerticalMarketCategory.where(name: VerticalMarketCategory::CITY_HALL_STAFF)
      @location.vertical_market_categories = [@vertical_market_categories.first]
    elsif params[:councillor_id].present?
      @location = Location.find(params[:councillor_id]).city_councillors.new
      @vertical_market_categories = VerticalMarketCategory.where(slug: 'city-councillors')
      @location.vertical_market_categories = @vertical_market_categories
    elsif params[:commissioner_id].present?
      @location = Location.find(params[:commissioner_id]).park_recreation_commissioners.new
      @vertical_market_categories = VerticalMarketCategory.where(slug: 'parks-recreation-commissioners')
      @location.vertical_market_categories = @vertical_market_categories
    else
      @location = Location.new
      @vertical_market_categories = categories_for_new_business

      OperatingHour.days.keys.each do |day|
        @location.operating_hours.build day: day
      end
    end

    # 3.times { @location.location_images.build }
    respond_to do |format|
      format.html
      format.json { render json: @location }
    end
  end

  # GET /locations/1/edit
  def edit
    @location = Location.unscoped.friendly.find(params[:id])

    if @location.is_profile
      redirect_to edit_citizen_path(@location.slug) and return
    end

    if @location.is_profile
      @vertical_market_categories = VerticalMarketCategory.where(slug: 'connectedcitizen')
    elsif @location.hall_id.present?
      @vertical_market_categories = VerticalMarketCategory.where(name: VerticalMarketCategory::CITY_HALL_STAFF)
    elsif @location.councillor_id.present?
      @vertical_market_categories = VerticalMarketCategory.where(slug: 'city-councillors')
    elsif @location.commissioner_id.present?
      @vertical_market_categories = VerticalMarketCategory.where(slug: 'parks-recreation-commissioners')
    else
      @vertical_market_categories = categories_without_municipality
    end
    cookies[:return_to] ||= request.referer

    unless @location.operating_hours.any?
      OperatingHour.days.keys.each do |day|
        @location.operating_hours.build day: day
      end
    end

    @managers = @location.managers.joins(:user).includes(:user)
    add_breadcrumb @location.name, "#{@base_path}business/#{@location.slug}"
    add_breadcrumb "Editing #{@location.name}"
  end

  def edit_citizen
    @location = Location.unscoped.friendly.find(params[:id])

    if @location.is_profile
      @vertical_market_categories = VerticalMarketCategory.where(slug: 'connectedcitizen')
      cookies[:return_to] ||= request.referer

      unless @location.operating_hours.any?
        OperatingHour.days.keys.each do |day|
          @location.operating_hours.build day: day
        end
      end

      @managers = @location.managers.joins(:user).includes(:user)
      add_breadcrumb @location.name, "#{@base_path}business/#{@location.slug}"
      add_breadcrumb "Editing #{@location.name}"

      render "edit"
    else
      redirect_to edit_location_path(params[:id])
    end
  end

  # POST /locations
  # POST /locations.json
  def create
    @location = Location.new(location_params)
    unless @location.sub_neighborhood.present?
      sub_neighborhood = Neighborhood.find_by_neighborhd params[:location][:sub_neighborhood_id]
      @location.sub_neighborhood = sub_neighborhood if sub_neighborhood.present?
    end

    respond_to do |format|
      if @location.save(context: :new_business_form)
        format.html { redirect_to @location, notice: 'Business was successfully created.' }
        format.json { render json: @location, status: :created, location: @location }
      else
        pr = location_params

        if pr[:hall_id].present?
          @vertical_market_categories = VerticalMarketCategory.where(name: VerticalMarketCategory::CITY_HALL_STAFF)
        elsif pr[:councillor_id].present?
          @vertical_market_categories = VerticalMarketCategory.where(slug: 'city-councillors')
        elsif pr[:commissioner_id].present?
          @vertical_market_categories = VerticalMarketCategory.where(slug: 'parks-recreation-commissioners')
        else
          @vertical_market_categories = categories_for_new_business
        end

        format.html { render action: "new" }
        format.json { render json: @location.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /locations/1
  # PUT /locations/1.json
  def update
    @location.assign_attributes(location_params)
    unless @location.sub_neighborhood.present?
      sub_neighborhood = Neighborhood.find_by_neighborhd params[:location][:sub_neighborhood_id]
      @location.sub_neighborhood = sub_neighborhood if sub_neighborhood.present?
    end

    respond_to do |format|
      if @location.save
        format.html {
          if @location.is_profile
            redirect_to show_citizen_path(@location.slug)
          else
            redirect_to cookies[:return_to].present? ? cookies[:return_to] : @location, notice: 'Location was successfully updated.'
          end
        }
        format.json { render json: { files: [@location.location_images.last.to_jq_upload]}, status: :created, location: @location }
      else
        puts location_params.to_yaml
        puts @location.errors.to_yaml

        # format.html { render action: "edit" }
        format.html {
          if @location.is_profile
            redirect_to edit_citizen_path(@location.slug)
          else
            redirect_to edit_location_path(@location)
          end
        }
        format.json { render json: @location.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /locations/1
  # DELETE /locations/1.json
  def destroy
    # Somebody in City Hall, Council or the Parks Board is deleted in the form of that page: back to it.
    listed_by = @location.hall || @location.councillor || @location.commissioner
    message = @location.destroy ? { notice: "#{@location.name} was deleted." } : { alert: @location.errors.full_messages.to_sentence }

    respond_to do |format|
      format.html { redirect_back fallback_location: listed_by ? edit_location_path(listed_by) : locations_path, allow_other_host: false, **message }
      format.json { @location.destroyed? ? head(:no_content) : render(json: @location.errors, status: :unprocessable_entity) }
    end
  end

  def update_status
    return unless valid_statuses? params[:status]

    @location.assign_attributes(status: params[:status])
    @location.save(validate: false)

    respond_to do |format|
      format.html do
        notice = @location.active? ? 'is active again.' : "is in-active now. Its page can't be opened any more."
        redirect_back fallback_location: locations_path, allow_other_host: false, notice: "#{@location.name} #{notice}"
      end
      format.json { render json: @location }
    end
  end

  def bulk_delete
    deleted, refused = Location.business.where(id: params[:location_ids]).partition(&:destroy)

    flash[:notice] = "#{helpers.pluralize(deleted.size, 'business')} #{deleted.one? ? 'was' : 'were'} deleted." if deleted.any?
    # The messages travel in a cookie, which has little room.
    reasons = refused.first(3).flat_map { |location| location.errors.full_messages }
    reasons << "The same for #{refused.size - 3} more." if refused.size > 3
    flash[:alert] = reasons.join(' ') if refused.any?
    redirect_back fallback_location: locations_path, allow_other_host: false
  end

  def claim
    # return redirect_back(fallback_location: location_path(@location)) if @location.user_ids.present?

    @location.stripe_plan_id = 'yearly-new'

    respond_to do |format|
      format.html {render layout: "application_v_2"}
    end
  end

  def claim_process
    # return redirect_back(fallback_location: location_path(@location)) if @location.user_ids.present?

    # @location.assign_attributes location_params.slice(:stripe_plan_id)
    # @location.payment_user = current_user

    # begin
      # if @location.payment_user.stripe_customer_id
        # customer = Stripe::Customer.retrieve @location.payment_user.stripe_customer_id
      # else
        # customer = Stripe::Customer.create email: @location.payment_user.email

        # @location.payment_user.stripe_customer_id = customer.id
        # @location.payment_user.save validate: false
      # end
    # rescue => e
      # flash[:error] = e.message
      # return redirect_to claim_location_path
    # end

    begin
      # subscription = customer.subscriptions.create plan: @location.stripe_plan_id,
                                                  #  source: params[:stripeToken]

      # @location.stripe_subscription_id = subscription.id
      # @location.users << current_user
      @location.super_admin = current_user  # set business_owner
      @location.claim_pending = true
      @location.save validate: false

      LocationMailer.pending_claim_email(@location, current_user).deliver

      redirect_to location_path(@location)
    rescue => e
      flash[:error] = e.message
      return redirect_to claim_location_path
    end
  end

  def approve_claim
    unless @location.super_admin
      return redirect_to pending_claims_locations_path, alert: "The claim on #{@location.name} can't be approved, because the account was deleted. Please reject it."
    end

    @location.users << @location.super_admin unless @location.user_ids.include?(@location.super_admin_id)
    @location.claim_pending = false
    if @location.save validate: false
      LocationMailer.claim_approved_email(@location, @location.super_admin).deliver
    end
    redirect_to pending_claims_locations_path, notice: "The claim on #{@location.name} was approved."
  end

  def reject_claim
    # @location.users.destroy_all
    user = @location.super_admin # nil when the account was deleted since
    @location.super_admin = nil
    @location.managers.find_by(user_id: user.id)&.destroy if user
    @location.claim_pending = false
    if @location.save validate: false
      LocationMailer.claim_rejected_email(@location, user).deliver if user
    end
    redirect_to pending_claims_locations_path, notice: "The claim on #{@location.name} was rejected."
  end

  def release
    # @location = Location.find(params[:id])
    @location.claim_pending = false
    @location.user_ids = nil
    @location.stripe_plan_id = nil
    @location.stripe_subscription_id = nil
    @location.payment_user = nil

    if @location.stripe_subscription_id
      begin
        customer = Stripe::Customer.retrieve @location.payment_user.stripe_customer_id
        customer.subscriptions.retrieve(@location.stripe_subscription_id).delete
      rescue
      end
    end

    @location.save
    redirect_to @location
  end

  def pending_claims
    @locations = Location.where(claim_pending: true).includes(:any_city, :super_admin).order(:name, :id)
  end

  def connected_advertiser
    @location = Location.friendly.find(params[:id])
  end

  def import
    @import_request = ImportRequest.new kind: "businesses"
  end

  def do_import
    @import_request = ImportRequest.new(params[:import_request] || {})
    return render action: :import unless @import_request.valid?

    @response = ImportService.new(@import_request).import!
    render action: :import unless @response.success?
  end

  # The businesses of the list's search, for Excel.
  def export
    found = sorted_businesses(business_search).pluck(:id, :name, :address, :address_1, :postal_code, :phone, :neighborhood_id)
    neighborhoods = Neighborhood.pluck(:nid, :neighborhd).to_h
    categories = VerticalMarketCategory.includes(:vertical_market).index_by(&:id)
    chosen = Location.joins(:vertical_market_categories).pluck(:id, 'vertical_market_categories.id').group_by(&:first)

    file = CSV.generate("\uFEFF") do |csv| # this mark tells Excel that it's UTF-8
      csv << %w[id name address address_1 postal_code phone neighborhood_nid neighborhood_neighborhd
                vertical_market_id vertical_market_name vertical_market_category_id vertical_market_category_name]
      found.each do |id, *texts, neighborhood_id|
        neighborhood = neighborhoods[neighborhood_id]
        own = chosen.fetch(id, []).map { |_, category_id| categories[category_id] }
        markets = own.filter_map(&:vertical_market).uniq

        csv << [id, *texts.map { |text| text_for_excel(text) }, (neighborhood_id if neighborhood), neighborhood,
                *[markets, own].flat_map { |list| [list.map(&:id).join('; '), list.map(&:name).join('; ')] }]
      end
    end

    send_data file, filename: 'businesses.csv', type: 'text/csv'
  end

  def categories_without_municipality
    VerticalMarketCategory.where.not(name: VerticalMarketCategory::CITY_HALL_PEOPLE).order(:name)
  end

  def get_provinces_by_country
    if params[:country_slug]
      @country = Country.find_by_id(params[:country_slug])
      render json: @country.provinces
    else
      render json: []
    end
  end

  def get_municipalites_by_province
    if params[:province_slug]
      @province = Province.find_by_id(params[:province_slug])
      render json: @province.municipalities
    else
      render json: []
    end
  end

  def get_cities_by_municipality
    if params[:municipality_slug]
      @municipality = Municipality.find_by_id(params[:municipality_slug])
      cities = @municipality.cities.select(City.without_geom_column)

      render json: cities
    else
      render json: []
    end
  end

  def get_districts_by_city
    if params[:city_slug]
      @city = City.find_by_id(params[:city_slug])
      render json: @city.districts
    else
      render json: []
    end
  end

  def get_neighborhoods_by_district
    if params[:district_slug]
      @district = District.find_by_id(params[:district_slug])
      neighborhoods = @district.neighborhoods.select(Neighborhood.without_geom_column)

      render json: neighborhoods
    else
      render json: []
    end
  end

  def get_sub_neighborhoods_by_neighborhood
    if params[:neighborhood_slug]
      @sub_neighborhood = Neighborhood.where(neighborhood_id: params[:neighborhood_slug]).select(Neighborhood.without_geom_column)
      render json: @sub_neighborhood
    else
      render json: []
    end
  end

  def connect_stripe
    @stripe_account_link = StripeService.new(location: @location, user: current_user).create_account_link

    redirect_to @stripe_account_link, allow_other_host: true
  end

  def disconnect_stripe
    StripeService.new(location: @location).remove_stripe_account

    redirect_to edit_location_url(@location)
  end

  private

  def admin_breadcrumbs
    add_breadcrumb 'Home', root_path
    return add_breadcrumb('Businesses') if action_name == 'index'

    add_breadcrumb 'Businesses', locations_path
    add_breadcrumb({ 'pending_claims' => 'Pending Claims', 'import' => 'Import', 'do_import' => 'Import' }.fetch(action_name, 'New'))
  end

  # What the search box and the "Active" filter of the list ask for. Personal pages aren't in it, they belong to a user.
  def business_search
    businesses = Location.business
    businesses = businesses.where(status: params[:status]) if Location.statuses.key?(params[:status])
    businesses.ransack(params[:q])
  end

  # The empty ones come last, whichever way the list is sorted.
  def sorted_businesses(search)
    by_name = [without_spaces(Location.arel_table[:name]), :id]
    sort = search.sorts.find(&:valid?)
    return search.result.order(*by_name) unless sort

    nothing = Arel.sql("''")
    value = without_spaces(sort.attr)
    empty = Arel::Nodes::NamedFunction.new('COALESCE', [value, nothing]).eq(nothing)
    search.result.reorder(empty, value.public_send(sort.dir), *by_name)
  end

  # Hundreds of names and addresses start with a space, a few postal codes with the kind that web pages use.
  def without_spaces(column)
    Arel::Nodes::NamedFunction.new('TRIM', [Arel::Nodes::NamedFunction.new('REPLACE', [column, Arel.sql("'\u00A0'"), Arel.sql("' '")])])
  end

  # A business can't be saved with one of the old categories that have no vertical market.
  def categories_for_new_business
    categories_without_municipality.where.associated(:vertical_market)
  end

  # A name that starts like a formula would run as one. A phone number with a plus in front is fine.
  def text_for_excel(text)
    text.to_s.match?(/\A([=@\t\r]|[+-](?![\d\s().-]*\z))/) ? "'#{text}" : text
  end

  # Where to go back to after signing in. A before_action, so cached visits set it too.
  def remember_return_to
    cookies[:return_to] = "#{@base_path}business/#{@location.slug}"
  end

  def check_active_location?
    @location = Location.unscoped.friendly.find(params[:id])

    return redirect_back fallback_location: root_path if @location.present? && @location.in_active?
  end

  # The edit forms, their saves and the Stripe buttons on them are for the business's managers and admins only
  # (Ability). load_and_authorize_resource can't check them: the edit actions load the business themselves (any slug or
  # id, any status), and the Stripe addresses have no :id, so it would only ask about businesses in general.
  def authorize_editing
    @location ||= Location.unscoped.friendly.find(params[:id])
    authorize! :update, @location
  end

  # Personal profiles are for signed-in members only, at /business/<slug> as at /citizen/<slug>, and kept out of
  # search engines (Gary, 2026-12-22). Declared before caches_page_for_visitors, so a stored page can't skip it.
  def profiles_for_members_only
    return unless @location&.is_profile

    response.headers['X-Robots-Tag'] = 'noindex'
    authenticate_user!
  end

  def valid_statuses? status
    [:active, :in_active].include? status.to_sym
  end

  def check_claim_business
    return redirect_to location_path(@location) if @location.business_owner.present?
  end

  # One click on "Approve" or "Reject" can send two requests: a double click, or a page of the old look, which loads its
  # scripts twice. The second one waits for the first, finds the claim answered and only goes back to the list.
  def answer_claim_once
    @location.with_lock do
      @location.claim_pending ? yield : redirect_to(pending_claims_locations_path)
    end
  end

  def set_location
    id_param = params[:id].presence || params[:location_id]
    @location = Location.unscoped.friendly.find(id_param)
  end

  # Without :slug: the address of a page comes from its name. One that is sent along could be another business's address,
  # or a script.
  def location_params
    params.require(:location).permit(:address, :address_1, :business_id, :city_id, :community_id, :country_id, :email, :fax, :import_hash,
      :imported, :latitude, :longitude, :name, :phone, :postal_code, :region_id, :show_fax, :show_phone, :show_address, :show_email,
      :show_toll_free, :province_id, :toll_free, :website_url, :logo,
      :brand_ids, :brand_tokens, :content, :vertical_market_categories, :district, :yp_lid, :yp_categories, :yp_neighborhoods, :sub_neighborhood_id,
      :city, :province, :district_id, :neighborhood, :country, :cover_photo, :neighborhood_id, :broker_id, :hall_id, :councillor_id, :commissioner_id, :business_improvement_area_id,
      :user, :delete_cover_photo, :delete_logo, :stripe_plan_id, :municipality_id, :is_profile,
      trade_association_ids: [], vertical_market_category_ids: [],
      media_attachments_attributes: {}, operating_hours_attributes: {}, location_images_attributes: {}, location_menus_attributes: {},
      status_updates_attributes: {}, blog_entries_attributes: {}, news_articles_attributes: {}, products_attributes: {},
      services_attributes: {}, events_attributes: {},)
  end
end
