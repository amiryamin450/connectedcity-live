class RentalUnitsController < ApplicationController
  before_action :load_rental_property
  load_and_authorize_resource :rental_unit, through: [:rental_property]

  # GET /rental_units
  # GET /rental_units.json
  def index
    @rental_units = @rental_property.rental_units

    respond_to do |format|
      format.html
      format.json { render json: @rental_units }
    end
  end

  # GET /rental_units/1
  # GET /rental_units/1.json
  def show

    @vertical_market = @location.vertical_market_categories.first.vertical_market


    add_breadcrumb @district.name, district_guide_path(@district) if @district
    add_breadcrumb @vertical_market.name, "#{@base_path}guide/#{@vertical_market.slug}"
    add_breadcrumb @location.vertical_market_categories.first.name, "#{@base_path}category/#{@location.vertical_market_categories.first.slug}"
    add_breadcrumb @location.name, "#{@base_path}business/#{@location.slug}"
    add_breadcrumb @rental_property.name, "/business/#{@location.slug}/rental_properties/#{@rental_property.slug}"
    add_breadcrumb "Unit: #{@rental_unit.unit_number}"




    respond_to do |format|
      format.html
      format.json { render json: @rental_unit }
    end
  end

  # GET /rental_units/new
  # GET /rental_units/new.json
  def new
    @rental_unit = @rental_property.rental_units.new

    respond_to do |format|
      format.html 
      format.json { render json: @rental_unit }
    end
  end

  # GET /rental_units/1/edit
  def edit
  end

  # POST /rental_units
  # POST /rental_units.json
  def create
    @rental_unit = @rental_property.rental_units.new(rental_unit_params)

    respond_to do |format|
      if @rental_unit.save
        format.html { redirect_to [@location, @rental_property, @rental_unit], notice: 'Rental unit was successfully created.' }
        format.json { render json: @rental_unit, status: :created, location: @rental_unit }
      else
        format.html { render action: "new" }
        format.json { render json: @rental_unit.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /rental_units/1
  # PUT /rental_units/1.json
  def update
    respond_to do |format|
      if @rental_unit.update(rental_unit_params)
        format.html { redirect_to [@location, @rental_property, @rental_unit], notice: 'Rental unit was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @rental_unit.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /rental_units/1
  # DELETE /rental_units/1.json
  def destroy
    @rental_unit.destroy

    respond_to do |format|
      format.html { redirect_to location_rental_property_rental_units_path(@location, @rental_property) }
      format.json { head :no_content }
    end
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
