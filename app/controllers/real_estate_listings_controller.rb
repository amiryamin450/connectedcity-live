class RealEstateListingsController < ApplicationController
  before_action :load_location
  before_action :load_real_estate_listing, only: [:show, :edit, :update, :destroy]
  load_and_authorize_resource :location
  load_and_authorize_resource :real_estate_listing, through: :location

  # GET /real_estate_listings
  # GET /real_estate_listings.json
  def index
    @real_estate_listings = @location.real_estate_listings
    respond_to do |format|
      format.html
      format.json { render json: @real_estate_listings }
    end
  end

  # GET /real_estate_listings/1
  # GET /real_estate_listings/1.json
  def show

    @vertical_market = @location.vertical_market_categories.first.vertical_market

    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
    add_breadcrumb @location.district.name, district_guide_path(@location.district) if @location.district
    add_breadcrumb @location.neighborhood.name if @location.neighborhood

    add_breadcrumb @vertical_market.name, "#{@base_path}guide/#{@vertical_market.slug}"
    add_breadcrumb @location.vertical_market_categories.first.name, "#{@base_path}category/#{@location.vertical_market_categories.first.slug}"
    add_breadcrumb @location.name, "#{@base_path}business/#{@location.slug}"
    add_breadcrumb @real_estate_listing.title

    respond_to do |format|
      format.html
      format.json { render json: @real_estate_listing }
    end
  end

  # GET /real_estate_listings/new
  # GET /real_estate_listings/new.json
  def new
    @real_estate_listing = @location.real_estate_listings.new
    respond_to do |format|
      format.html
      format.json { render json: @real_estate_listing }
    end
  end

  # GET /real_estate_listings/1/edit
  def edit
  end

  # POST /real_estate_listings
  # POST /real_estate_listings.json
  def create
    @real_estate_listing = @location.real_estate_listings.new(real_estate_listing_params)

    respond_to do |format|
      if @real_estate_listing.save
        format.html { redirect_to [@location, @real_estate_listing], notice: 'Real estate listing was successfully created.' }
        format.json { render json: @real_estate_listing, status: :created, location: @real_estate_listing }
      else
        format.html { render action: "new" }
        format.json { render json: @real_estate_listing.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /real_estate_listings/1
  # PUT /real_estate_listings/1.json
  def update


    respond_to do |format|
      if @real_estate_listing.update(real_estate_listing_params)
        format.html { redirect_to [@location, @real_estate_listing], notice: 'Real estate listing was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @real_estate_listing.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /real_estate_listings/1
  # DELETE /real_estate_listings/1.json
  def destroy

    @real_estate_listing.destroy

    respond_to do |format|
      format.html { redirect_to location_real_estate_listings_url }
      format.json { head :no_content }
    end
  end

  private

  def real_estate_listing_params
    params.require(:real_estate_listing).permit(
      :listing_source,
      :email,
      :web_bug_url,
      :listing_source_id,
      :provider_listing_id,
      :provider,
      :regional_mls_number,
      :regional_mls_number_visible,
      :last_update_date,
      :status,
      :title,
      :detail_view_url,
      :country,
      :province,
      :address,
      :address_visible,
      :address_suite,
      :postal_code,
      :latitude,
      :longitude,
      :city,
      :description,
      :list_price,
      :tax_amount,
      :property_type,
      :style,
      :lot_comment,
      :lot_legal,
      :rental_price,
      :rental_period,
      :rental_currency,
      :bedrooms,
      :bedroom_comment,
      :bathrooms,
      :bathroom_comment,
      :garage,
      :garage_stalls,
      :garage_style,
      :garage_comment,
      :living_area,
      :living_area_unit,
      :year_built,
      :year_built_comment,
      :broker_name,
      :list_date,
      :virtual_tour_url,
      :association_fee,
      :association_fee_period,
      :association_fee_currency,
      :neighborhood,
      :location,
      :slug,
      :city_id,
      :country_id,
      :province_id,
      :location_id,
      :main_image,
      :district_id,
      :neighborhood_id,
      :status_updates_attributes,
      new_images: [],
      real_estate_listing_images_attributes: [:id, :_destroy]
    )
  end

  def load_location
    @location = Location.unscoped.friendly.find(params[:location_id])
  end

  # The addresses have names in them, and CanCan only finds records by their number.
  def load_real_estate_listing
    @real_estate_listing = @location.real_estate_listings.friendly.find(params[:id])
  end
end
