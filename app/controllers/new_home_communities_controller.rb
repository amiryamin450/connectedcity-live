class NewHomeCommunitiesController < ApplicationController
  before_action :load_location
  before_action :load_new_home_community, except: [:index, :new, :create]
  load_and_authorize_resource :new_home_community, through: [:location], except: :index

  # GET /new_home_communities, all of them, and /business/<name>/new_home_communities, those of a business
  def index
    authorize! :index, NewHomeCommunity
    communities = @location ? @location.new_home_communities : NewHomeCommunity.not_private
    @new_home_communities = communities.includes(:city, :province, :district, :location).order(:name)

    respond_to do |format|
      format.html
      format.json { render json: @new_home_communities }
    end
  end

  # GET /new_home_communities/1
  # GET /new_home_communities/1.json
  def show
    @vertical_market = @location.vertical_market_categories.first.vertical_market


    add_breadcrumb @district.name, district_guide_path(@district) if @district
    add_breadcrumb @vertical_market.name, "#{@base_path}guide/#{@vertical_market.slug}"
    add_breadcrumb @location.vertical_market_categories.first.name, "#{@base_path}category/#{@location.vertical_market_categories.first.slug}"
    add_breadcrumb @location.name, "#{@base_path}business/#{@location.slug}"
    add_breadcrumb @new_home_community.name

    respond_to do |format|
      format.html
      format.json { render json: @new_home_community }
    end
  end

  # GET /new_home_communities/new
  # GET /new_home_communities/new.json
  def new
    @new_home_community = @location.new_home_communities.new

    respond_to do |format|
      format.html 
      format.json { render json: @new_home_community }
    end
  end

  # GET /new_home_communities/1/edit
  def edit
  end

  # POST /new_home_communities
  # POST /new_home_communities.json
  def create
    @new_home_community = @location.new_home_communities.new(new_home_community_params)

    respond_to do |format|
      if @new_home_community.save
        format.html { redirect_to [@location, @new_home_community], notice: 'New home community was successfully created.' }
        format.json { render json: @new_home_community, status: :created, location: @new_home_community }
      else
        format.html { render action: "new" }
        format.json { render json: @new_home_community.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /new_home_communities/1
  # PUT /new_home_communities/1.json
  def update
    respond_to do |format|
      if @new_home_community.update(new_home_community_params)
        format.html { redirect_to [@location, @new_home_community], notice: 'New home community was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @new_home_community.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /new_home_communities/1
  # DELETE /new_home_communities/1.json
  def destroy
    @new_home_community.destroy

    respond_to do |format|
      format.html { redirect_to location_new_home_communities_path(@location) }
      format.json { head :no_content }
    end
  end

  def destroy_status_update
    @new_home_community.status_updates.find(params[:id]).destroy
    redirect_to [@location, @new_home_community]
  end

  private

  # The addresses have names in them, and CanCan only finds records by their number.
  def load_location
    @location = Location.friendly.find(params[:location_id]) if params[:location_id]
  end

  def load_new_home_community
    @new_home_community = @location.new_home_communities.friendly.find(params[:new_home_community_id] || params[:id]) if @location
  end

  def new_home_community_params
    params.require(:new_home_community).permit(:city_id, :description, :highlights, :name,
      :neighborhood_id, :province_id, :city, :province, :location, :neighborhood, :district_id, :cover_photo,
      :address, :postal_code, :latitude, :longitude, :status_updates_attributes, :logo, :style)
  end
end
