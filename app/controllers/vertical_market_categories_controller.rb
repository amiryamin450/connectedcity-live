class VerticalMarketCategoriesController < ApplicationController
  layout 'application_v_2'
  load_and_authorize_resource find_by: :slug, except: [:show_auto_listing_makers, :show]
  before_action :put_city_first, only: :show
  before_action :admin_breadcrumbs, only: [:index, :new, :create, :edit, :update]

  # GET /admin/vertical_market_categories
  # GET /admin/vertical_market_categories.json
  def index
    @search = VerticalMarketCategory.ransack(params[:q])
    without_market = VerticalMarketCategory.where.missing(:vertical_market)
    @without_market_count = without_market.count
    categories = @search.result
    categories = categories.merge(without_market) if params[:without_market]
    categories = categories.includes(:vertical_market).order(:name)

    @vertical_market_categories = categories.page(params[:page].to_s)
    # The last page is gone when the only category on it was deleted.
    @vertical_market_categories = categories.page(@vertical_market_categories.total_pages) if @vertical_market_categories.out_of_range?
    @business_counts = VerticalMarketCategory.location_counts(@vertical_market_categories.map(&:id))

    respond_to do |format|
      format.html
      format.json { render json: @vertical_market_categories }
    end
  end

  # GET /admin/vertical_market_categories/1
  # GET /admin/vertical_market_categories/1.json
  def show
    set_region
    set_subregion
    set_city
    set_district
    set_neighborhood

    @vertical_market_category = VerticalMarketCategory.friendly.find(params[:id])
    # Some old categories, like the car makes, were in a channel that's gone.
    @vertical_market = @vertical_market_category.vertical_market or raise ActiveRecord::RecordNotFound

    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path

    @municipality = params[:municipality_slug] ? Municipality.find_by_slug(params[:municipality_slug]) : nil
    @city = nil if @municipality # otherwise the city of the address, or Vancouver (set_up)
    @district = params[:district_slug] ? District.find_by_slug(params[:district_slug]) : nil
    @neighborhood = params[:neighborhood_slug] ? Neighborhood.find_by_slug(:neighborhood_slug) : nil
    @sub_neighborhood = params[:sub_neighborhood_slug] ? Neighborhood.find_by_slug(:sub_neighborhood_slug) : nil
    @current_district = (@municipality&.name || @sub_neighborhood&.name || @neighborhood&.name || @district&.name || @city&.name || 'Vancouver')

    add_breadcrumb @vertical_market_category.vertical_market.parent.name, "#{@base_path}guide/#{@vertical_market_category.vertical_market.parent.slug}" unless @vertical_market_category.vertical_market.parent.nil?
    add_breadcrumb @vertical_market_category.vertical_market.name, "#{@base_path}guide/#{@vertical_market_category.vertical_market.slug}"
    add_breadcrumb @vertical_market_category.name

    respond_to do |format|
      format.html
      format.json { render json: @vertical_market_category }
    end
  end

  def show_auto_listing_makers
    unless params[:make].in? AutomotiveListing.available_in(@municipality.try(:id), @city.id, @district.try(:id), @neighborhood.try(:id), @sub_neigborhood.try(:id)).pluck("DISTINCT make")
      raise ActiveRecord::RecordNotFound.new("AutoMake #{params[:make]} have not appeared in current local yet, city_id: #{@city.id}, district_id: #{@district.try(:id)}, neighborhood_id: #{@neighborhood.try(:id)}")
    end

    @vertical_market = VerticalMarket.find_by!(name: 'Auto Listings')
    authorize! :show, @vertical_market
    unless @vertical_market_category = @vertical_market.vertical_market_categories.where(name: params[:make]).first
      @vertical_market_category = @vertical_market.vertical_market_categories.create(name: params[:make], slug: params[:make].strip.gsub(' ', '_').downcase)
    end
    crumb_with_fake_category @district.try(:id), @neighborhood.try(:id)
    page = params[:page] || 1
    @auto_make ||= params[:make]
    @auto_listings = @vertical_market_category.get_auto_listings_paged(params[:make], @municipality.try(:id), @city.id, page,
    @district.try(:id), @neighborhood.try(:id), @sub_neigborhood.try(:id))
    @markers = @auto_listings.map(&:location).uniq.map do |location|
      {
        name: location.name,
        url: url_for(location),
        latitude: location.latitude,
        longitude: location.longitude,
        thumb: location.logo.file? ? location.logo.url(:bia_display) : nil
      }
    end.to_json
  end

  # GET /admin/vertical_market_categories/new
  # GET /admin/vertical_market_categories/new.json
  def new
    @vertical_market_category = VerticalMarketCategory.new

    respond_to do |format|
      format.html 
      format.json { render json: @vertical_market_category }
    end
  end

  # GET /admin/vertical_market_categories/1/edit
  def edit
    # Some old categories still have the number of a deleted vertical market: their box starts empty.
    @vertical_market_category.vertical_market_id = nil unless @vertical_market_category.vertical_market
  end

  # POST /admin/vertical_market_categories
  # POST /admin/vertical_market_categories.json
  def create
    @vertical_market_category = VerticalMarketCategory.new(vertical_market_category_params)

    respond_to do |format|
      if @vertical_market_category.save
        format.html { redirect_to @vertical_market_category, notice: 'Vertical market category was successfully created.' }
        format.json { render json: @vertical_market_category, status: :created, location: @vertical_market_category }
      else
        format.html { render action: "new" }
        format.json { render json: @vertical_market_category.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /admin/vertical_market_categories/1
  # PUT /admin/vertical_market_categories/1.json
  def update
    # @vertical_market_category = VerticalMarketCategory.find(params[:id])

    respond_to do |format|
      if @vertical_market_category.update(vertical_market_category_params)
        format.html { redirect_to @vertical_market_category, notice: 'Vertical market category was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @vertical_market_category.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /admin/vertical_market_categories/1
  # DELETE /admin/vertical_market_categories/1.json
  def destroy
    # @vertical_market_category = VerticalMarketCategory.find(params[:id])

    respond_to do |format|
      # Back to the same page of the list, or the same search.
      if @vertical_market_category.destroy
        format.html { redirect_back_or_to vertical_market_categories_url, notice: "#{@vertical_market_category.name} was deleted." }
        format.json { head :no_content }
      else
        format.html { redirect_back_or_to vertical_market_categories_url, alert: @vertical_market_category.errors.full_messages.to_sentence }
        format.json { render json: @vertical_market_category.errors, status: :unprocessable_entity }
      end
    end
  end

  private

    # Home > Vertical Market Categories > Bakeries
    def admin_breadcrumbs
      add_breadcrumb 'Home', root_path
      return add_breadcrumb('Vertical Market Categories') if action_name == 'index'

      add_breadcrumb 'Vertical Market Categories', vertical_market_categories_path
      add_breadcrumb @vertical_market_category.name_in_database || 'New'
    end

    def crumb_with_fake_category(district_id = nil, neighborhood_id = nil)
      add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
      add_breadcrumb district.name, district_guide_path(district) if district_id.present? && district.where(id: district_id).first
      add_breadcrumb neighborhood.name if neighborhood_id.present? && neighborhood = Neighborhood.where(id: neighborhood_id).first

      @vertical_market.ancestors.each do |ancestor|
        add_breadcrumb ancestor.name, "#{@base_path}guide/#{ancestor.slug}"
      end

      add_breadcrumb "#{@vertical_market.name}", "#{@base_path}guide/#{@vertical_market.slug}"
      add_breadcrumb "#{@vertical_market_category.name} Lists"
    end

    def vertical_market_category_params
      params.require(:vertical_market_category).permit(:description, :name, :slug, :vertical_market_id, :default_logo, :search_term)
    end
end