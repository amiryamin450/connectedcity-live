class RealEstateListingsController < ApplicationController
  include HousingPages

  before_action :load_location
  before_action :load_real_estate_listing, only: [:show, :edit, :update, :destroy]
  load_and_authorize_resource :location
  load_and_authorize_resource :real_estate_listing, through: :location

  # GET /business/<name>/listings
  def index
    @real_estate_listings = @location.real_estate_listings
  end

  # GET /business/<name>/listings/1
  def show
    add_business_breadcrumbs
    add_breadcrumb @real_estate_listing.title
  end

  # GET /business/<name>/listings/new
  def new
  end

  # GET /business/<name>/listings/1/edit
  def edit
  end

  # POST /business/<name>/listings
  # CanCanCan has built the listing from the form, with its photos.
  def create
    if @real_estate_listing.save
      redirect_to [@location, @real_estate_listing], notice: 'Real estate listing was successfully created.'
    else
      render action: 'new'
    end
  end

  # PUT /business/<name>/listings/1
  def update
    if @real_estate_listing.update(real_estate_listing_params)
      redirect_to [@location, @real_estate_listing], notice: 'Real estate listing was successfully updated.'
    else
      render action: 'edit'
    end
  end

  # DELETE /business/<name>/listings/1
  def destroy
    @real_estate_listing.destroy
    redirect_to location_real_estate_listings_url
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
