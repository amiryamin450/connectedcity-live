class RentalPropertiesController < ApplicationController
  include HousingPages

  before_action :load_location
  before_action :load_rental_property, except: [:index, :new, :create]
  load_and_authorize_resource :location
  load_and_authorize_resource :rental_property, through: [:location]

  # GET /business/<name>/rental_properties
  def index
    @rental_properties = @location.rental_properties.includes(:city)
  end

  # GET /business/<name>/rental_properties/1
  def show
    add_business_breadcrumbs
    add_breadcrumb @rental_property.name
  end

  # GET /business/<name>/rental_properties/new
  def new
  end

  # GET /business/<name>/rental_properties/1/edit
  def edit
  end

  # POST /business/<name>/rental_properties
  # CanCanCan has built the property from the form.
  def create
    if @rental_property.save
      redirect_to [@location, @rental_property], notice: 'Rental property was successfully created.'
    else
      render action: 'new'
    end
  end

  # PUT /business/<name>/rental_properties/1
  def update
    if @rental_property.update(rental_property_params)
      redirect_to [@location, @rental_property], notice: 'Rental property was successfully updated.'
    else
      render action: 'edit'
    end
  end

  # DELETE /business/<name>/rental_properties/1
  def destroy
    @rental_property.destroy
    redirect_to location_rental_properties_path(@location)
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
      :website_url, :location_id, :location, :cover_photo, :district_id, :style)
  end
end
