# The cars of a dealer.
class AutomotiveListingsController < ApplicationController
  include HousingPages

  before_action :load_location
  load_and_authorize_resource :automotive_listing, through: :location

  # GET /business/<name>/automotive_listings
  def index
    @automotive_listings = @location.automotive_listings.order(id: :desc)
  end

  # GET /business/<name>/automotive_listings/1
  def show
    add_business_breadcrumbs
    add_breadcrumb @automotive_listing.title
  end

  # GET /business/<name>/automotive_listings/new
  def new
  end

  # GET /business/<name>/automotive_listings/1/edit
  def edit
  end

  # POST /business/<name>/automotive_listings
  # CanCanCan has built the listing from the form, with its photos.
  def create
    if @automotive_listing.save
      redirect_to [@location, @automotive_listing], notice: 'Automotive listing was successfully created.'
    else
      render action: 'new'
    end
  end

  # PUT /business/<name>/automotive_listings/1
  def update
    if @automotive_listing.update(automotive_listing_params)
      redirect_to [@location, @automotive_listing], notice: 'Automotive listing was successfully updated.'
    else
      render action: 'edit'
    end
  end

  # DELETE /business/<name>/automotive_listings/1
  def destroy
    @automotive_listing.destroy
    redirect_to location_automotive_listings_path(@location), notice: "#{@automotive_listing.title} was deleted."
  end

  private

  def load_location
    @location = Location.friendly.find(params[:location_id])
  end

  def automotive_listing_params
    params.require(:automotive_listing).permit(
      :title, :status, :vehicle_type, :accident, :accident_description, :price, :year, :make, :model, :trim_level,
      :exterior_color, :interior_color, :enigine, :drivetrain, :transmission, :body, :mileage, :stock_number, :description,
      :powertrain_specs, :suspension_specs, :specs, :entertainment_features, :seats_and_trim, :convenience_features,
      :body_exterior, :lighting_visibility_instruments, :saftey_and_security, :main_image,
      new_images: [], sub_images_attributes: [:id, :_destroy]
    )
  end
end
