class NewHomeCommunitiesController < ApplicationController
  include HousingPages

  before_action :load_location
  before_action :load_new_home_community, except: [:index, :new, :create]
  load_and_authorize_resource :new_home_community, through: [:location], except: :index

  # GET /new_home_communities, all of them, and /business/<name>/new_home_communities, those of a business
  def index
    authorize! :index, NewHomeCommunity
    communities = @location ? @location.new_home_communities : NewHomeCommunity.all
    @new_home_communities = communities.includes(:city, :province, :district, :location).order(:name)
  end

  # GET /business/<name>/new_home_communities/1
  def show
    add_business_breadcrumbs
    add_breadcrumb @new_home_community.name
  end

  # GET /business/<name>/new_home_communities/new
  def new
  end

  # GET /business/<name>/new_home_communities/1/edit
  def edit
  end

  # POST /business/<name>/new_home_communities
  # CanCanCan has built the community from the form.
  def create
    if @new_home_community.save
      redirect_to [@location, @new_home_community], notice: 'New home community was successfully created.'
    else
      render action: 'new'
    end
  end

  # PUT /business/<name>/new_home_communities/1
  def update
    if @new_home_community.update(new_home_community_params)
      redirect_to [@location, @new_home_community], notice: 'New home community was successfully updated.'
    else
      render action: 'edit'
    end
  end

  # DELETE /business/<name>/new_home_communities/1
  def destroy
    @new_home_community.destroy
    redirect_to location_new_home_communities_path(@location)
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
      :address, :postal_code, :latitude, :longitude, :logo, :style)
  end
end
