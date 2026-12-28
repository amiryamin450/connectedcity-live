class RentalUnitsController < ApplicationController
  include HousingPages

  before_action :load_rental_property
  load_and_authorize_resource :rental_unit, through: [:rental_property]

  # GET /business/<name>/rental_properties/1/rental_units
  def index
    @rental_units = @rental_property.rental_units
  end

  # GET /business/<name>/rental_properties/1/rental_units/1
  def show
    add_business_breadcrumbs
    add_breadcrumb @rental_property.name, location_rental_property_path(@location, @rental_property)
    add_breadcrumb "Unit #{@rental_unit.unit_number}"
  end

  # GET /business/<name>/rental_properties/1/rental_units/new
  def new
  end

  # GET /business/<name>/rental_properties/1/rental_units/1/edit
  def edit
  end

  # POST /business/<name>/rental_properties/1/rental_units
  # CanCanCan has built the unit from the form.
  def create
    if @rental_unit.save
      redirect_to [@location, @rental_property, @rental_unit], notice: 'Rental unit was successfully created.'
    else
      render action: 'new'
    end
  end

  # PUT /business/<name>/rental_properties/1/rental_units/1
  def update
    if @rental_unit.update(rental_unit_params)
      redirect_to [@location, @rental_property, @rental_unit], notice: 'Rental unit was successfully updated.'
    else
      render action: 'edit'
    end
  end

  # DELETE /business/<name>/rental_properties/1/rental_units/1
  def destroy
    @rental_unit.destroy
    redirect_to location_rental_property_rental_units_path(@location, @rental_property)
  end

  private

  # The addresses have names in them, and CanCan only finds records by their number.
  def load_rental_property
    @location = Location.friendly.find(params[:location_id])
    @rental_property = @location.rental_properties.friendly.find(params[:rental_property_id])
  end

  def rental_unit_params
    params.require(:rental_unit).permit(:availability, :bathrooms, :bedrooms, :date_available, :description,
      :flooring_types, :included_appliances, :living_area, :property_id, :rent_amount, :unit_number,
      :rental_property, :rental_property_id, :cover_photo)
  end
end
