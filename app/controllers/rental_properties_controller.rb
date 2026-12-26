class RentalPropertiesController < ApplicationController
  before_action :load_location
  before_action :load_rental_property, except: [:index, :new, :create]
  load_and_authorize_resource :location
  load_and_authorize_resource :rental_property, through: [:location]

  # GET /rental_properties
  # GET /rental_properties.json
  def index
    @rental_properties = @location.rental_properties
    respond_to do |format|
      format.html
      format.json { render json: @rental_properties }
    end
  end

  # GET /rental_properties/1
  # GET /rental_properties/1.json
  def show

   @vertical_market = @location.vertical_market_categories.first.vertical_market

    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path

    # FIXME Cities don't currently work but should be part of the breadcrumbs.
    #       Once support for more than once city has been added, fix this.
    add_breadcrumb @city.name, root_path if @city
    add_breadcrumb @location.district.name, district_guide_path(@location.district) if @location.district
    add_breadcrumb @location.neighborhood.name if @location.neighborhood

    add_breadcrumb @vertical_market.name, "#{@base_path}guide/#{@vertical_market.slug}"
    add_breadcrumb @location.vertical_market_categories.first.name, "#{@base_path}category/#{@location.vertical_market_categories.first.slug}"
    add_breadcrumb @location.name, "#{@base_path}business/#{@location.slug}"
    add_breadcrumb @rental_property.name

    respond_to do |format|
      format.html
      format.json { render json: @rental_property }
    end
  end

  # GET /rental_properties/new
  # GET /rental_properties/new.json
  def new
    @rental_property = @location.rental_properties.new

    respond_to do |format|
      format.html 
      format.json { render json: @rental_property }
    end
  end

  # GET /rental_properties/1/edit
  def edit
  end

  # POST /rental_properties
  # POST /rental_properties.json
  def create
    @rental_property = @location.rental_properties.new(rental_property_params)

    respond_to do |format|
      if @rental_property.save
        format.html { redirect_to [@location, @rental_property], notice: 'Rental property was successfully created.' }
        format.json { render json: @rental_property, status: :created, location: @rental_property }
      else
        format.html { render action: "new" }
        format.json { render json: @rental_property.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /rental_properties/1
  # PUT /rental_properties/1.json
  def update
    respond_to do |format|
      if @rental_property.update(rental_property_params)
        format.html { redirect_to [@location, @rental_property], notice: 'Rental property was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @rental_property.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /rental_properties/1
  # DELETE /rental_properties/1.json
  def destroy
    @rental_property.destroy

    respond_to do |format|
      format.html { redirect_to location_rental_properties_path(@location) }
      format.json { head :no_content }
    end
  end

  def destroy_status_update
    @rental_property.status_updates.find(params[:id]).destroy
    redirect_to [@location, @rental_property]
  end

  private

  # The addresses have names in them, and CanCan only finds records by their number.
  def load_location
    @location = Location.friendly.find(params[:location_id])
  end

  def load_rental_property
    @rental_property = @location.rental_properties.friendly.find(params[:rental_property_id] || params[:id])
  end

  def rental_property_params
    params.require(:rental_property).permit(:active, :address_1, :address_2, :city_id, :description,
      :email, :facebook_url, :fax, :garage_types, :included_utilities,
      :latitude, :longitude, :name, :neighborhood_description, :neighborhood_highlights,
      :neighborhood_id, :pet_restrictions, :phone, :phone_count, :postal_code, :pov,
      :property_features, :property_highlights, :province_id, :restrictions, :slug, :tag_line,
      :website_url, :location_id, :location, :cover_photo, :district_id, :status_updates_attributes, :style)
  end
end
