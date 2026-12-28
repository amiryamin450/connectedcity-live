class NewHomesController < ApplicationController
  include HousingPages

  before_action :load_new_home_community
  before_action :load_new_home, only: [:show, :edit, :update, :destroy]
  load_and_authorize_resource :new_home, through: [:new_home_community]

  # GET /new_home_communities/1/new_homes
  def index
    @new_homes = @new_home_community.new_homes.includes(:city, :province)
  end

  # GET /business/<name>/new_home_communities/1/new_homes/1
  def show
    add_business_breadcrumbs
    add_breadcrumb @new_home_community.name, location_new_home_community_path(@location, @new_home_community)
    add_breadcrumb @new_home.title
  end

  # GET /new_home_communities/1/new_homes/new
  def new
  end

  # GET /new_home_communities/1/new_homes/1/edit
  def edit
  end

  # POST /new_home_communities/1/new_homes
  # CanCanCan has built the home from the form.
  def create
    if @new_home.save
      redirect_to new_home_community_new_homes_path(@new_home_community), notice: 'New home was successfully created.'
    else
      render action: 'new'
    end
  end

  # PUT /new_home_communities/1/new_homes/1
  def update
    if @new_home.update(new_home_params)
      redirect_to new_home_community_new_homes_path(@new_home_community), notice: 'New home was successfully updated.'
    else
      render action: 'edit'
    end
  end

  # DELETE /new_home_communities/1/new_homes/1
  def destroy
    @new_home.destroy
    redirect_to new_home_community_new_homes_path(@new_home_community)
  end

  private

  # The addresses have names in them, and CanCan only finds records by their number.
  def load_new_home_community
    @new_home_community = NewHomeCommunity.friendly.find(params[:new_home_community_id])
    @location = @new_home_community.location
  end

  def load_new_home
    @new_home = @new_home_community.new_homes.friendly.find(params[:id])
  end

  def new_home_params
    params.require(:new_home).permit(:address, :address_suite, :association_fee, :association_fee_period, :bathroom_comment,
      :bathrooms, :bedroom_comment, :bedrooms, :city_id, :country_id, :description, :detail_view_url,
      :latitude, :living_area, :longitude, :neighborhood_id, :postal_code, :province_id, :slug, :title,
      :virtual_tour_url, :year_built, :list_price, :tax_amount, :cover_photo)
  end
end
