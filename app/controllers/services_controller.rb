class ServicesController < ApplicationController
  before_action :load_service, only: [:show, :edit, :update, :destroy]
  before_action :load_location
  load_resource :location
  load_and_authorize_resource :service, through: [:location]
  layout "application_v_2"

  # GET /services
  # GET /services.json
  def index
    @services = @location.services

    respond_to do |format|
      format.html
      format.json { render json: @services }
    end
  end

  # GET /services/1
  # GET /services/1.json
  def show
    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
    add_breadcrumb @service.location.district.name, district_guide_path(@service.location.district) if @service.location.district
    add_breadcrumb @service.location.neighborhood.name if @service.location.neighborhood
    add_breadcrumb @service.location.broker.name, "#{@base_path}business/#{@service.location.broker.slug}" if @service.location.broker.present?
    add_breadcrumb @service.location.name, "#{@base_path}business/#{@service.location.slug}"
    add_breadcrumb @service.name

    respond_to do |format|
      format.html
      format.json { render json: @service }
    end
  end

  # GET /services/new
  # GET /services/new.json
  def new
    @service = @location.services.new

    respond_to do |format|
      format.html
      format.json { render json: @service }
    end
  end

  # GET /services/1/edit
  def edit
  end

  # POST /services
  # POST /services.json
  def create
    @service = @location.services.new(service_params)

    respond_to do |format|
      if @service.save
        format.html { redirect_to action: :index, notice: 'Service was successfully created.' }
        format.json { render json: @service, status: :created, location: @service }
      else
        format.html { render action: "new" }
        format.json { render json: @service.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /services/1
  # PUT /services/1.json
  def update
    respond_to do |format|
      if @service.update(service_params)
        format.html { redirect_to action: :index, notice: 'Service was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @service.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /services/1
  # DELETE /services/1.json
  def destroy
    @service.destroy

    respond_to do |format|
      format.html { redirect_to location_services_url }
      format.json { head :no_content }
    end
  end

  private

  def service_params
    params.require(:service).permit(:description, :name, :sku, :slug, :location_id, :image, :price, new_photos: [], remove_photo_ids: [])
  end

  def load_location
    @location = Location.friendly.find(params[:location_id])
  end

  def load_service
    @service = Service.friendly.find(params[:id])
  end
end
