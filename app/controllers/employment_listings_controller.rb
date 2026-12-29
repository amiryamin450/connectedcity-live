class EmploymentListingsController < ApplicationController
  before_action :set_location, only: [:index, :new, :create, :edit, :update, :show, :destroy]
  load_and_authorize_resource :location, except: [:guide]
  before_action :load_employment_listing, except: [:guide, :index, :new, :create]
  load_and_authorize_resource :employment_listing, through: [:location], except: [:guide]
  layout "application_v_2"

  # GET /employment_listings
  # GET /employment_listings.json
  def index
    if user_signed_in? && @location.user_ids.include?(current_user.id)
      @employment_listings = EmploymentListing.unscoped.where(location_id: @location.id)
    else
      @employment_listings = @location.employment_listings
    end

    respond_to do |format|
      format.html
      format.json { render json: @employment_listings }
    end
  end

  # GET /employment-opportunities
  # The newest open jobs of every category, or what matches the area, the category and the words somebody chose.
  def guide
    @vertical_market = VerticalMarket.find_by_slug('employment-opportunities')
    @city = City.find(5915022)
    @employment_categories = EmploymentCategory.order(:name).to_a
    load_areas

    @category = @employment_categories.find { |category| category.slug == params[:category] }
    @words = params[:search].to_s.strip

    jobs = EmploymentListing.joins(:location) # not the ones whose business is gone
    jobs = jobs.merge(Location.where(@chosen_area)) if @chosen_area # where(locations: …) would mean the jobs' own column of that name
    jobs = jobs.where(employment_category_id: @category.id) if @category
    @words.split.first(10).each do |word|
      jobs = jobs.where('employment_listings.title LIKE :word OR employment_listings.description LIKE :word OR locations.name LIKE :word', word: "%#{EmploymentListing.sanitize_sql_like(word)}%")
    end
    # Of one category up to 120. Of every category the newest 12: "See All" has the rest.
    ranked = jobs.select('employment_listings.id, ROW_NUMBER() OVER (PARTITION BY employment_category_id ORDER BY employment_listings.id DESC) AS nth')
    newest = EmploymentListing.unscoped.from(ranked, :ranked).where('nth <= ?', @category ? 120 : 12).pluck('ranked.id')
    @jobs = EmploymentListing.where(id: newest).includes(:location).order(id: :desc).group_by(&:employment_category_id)
  end


  # GET /employment_listings/1
  # GET /employment_listings/1.json
  def show
    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, @base_path
    add_breadcrumb 'Employment Opportunities', employment_opportunity_url
    # Without a category: an old job whose category was deleted.
    if (category = @employment_listing.employment_category)
      add_breadcrumb category.name, employment_category_path(category)
    end
    add_breadcrumb @location.name, location_path(@location)
    add_breadcrumb @employment_listing.title

    respond_to do |format|
      format.html
      format.json { render json: @employment_listing }
    end
  end

  # GET /employment_listings/new
  # GET /employment_listings/new.json
  def new
    @employment_listing = @location.employment_listings.new(application_deadline: Time.now + 2.weeks)

    respond_to do |format|
      format.html
      format.json { render json: @employment_listing }
    end
  end

  # GET /employment_listings/1/edit
  def edit

  end

  # POST /employment_listings
  # POST /employment_listings.json
  def create
    @employment_listing = @location.employment_listings.new(employment_listing_params)

    respond_to do |format|
      if @employment_listing.save
        format.html { redirect_to action: :index, notice: 'Employment listing was successfully created.' }
        format.json { render json: @employment_listing, status: :created, location: @employment_listing }
      else
        format.html { render action: "new" }
        format.json { render json: @employment_listing.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /employment_listings/1
  # PUT /employment_listings/1.json
  def update
    respond_to do |format|
      if @employment_listing.update(employment_listing_params)
        format.html { redirect_to action: :index, notice: 'Employment listing was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @employment_listing.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /employment_listings/1
  # DELETE /employment_listings/1.json
  def destroy
    @employment_listing.destroy

    respond_to do |format|
      format.html { redirect_to location_employment_listings_url }
      format.json { head :no_content }
    end
  end

  private

  # The three area boxes on the Jobs page, as [name, id, id of the area around it], and the smallest area chosen.
  def load_areas
    @districts = @city.districts.pluck(:name, :id)
    @neighbourhoods = Neighborhood.where(district_id: @districts.map(&:second), neighborhood_id: nil).pluck(:neighborhd, :nid, :district_id)
    @sub_neighbourhoods = Neighborhood.where(neighborhood_id: @neighbourhoods.map(&:second)).pluck(:neighborhd, :nid, :neighborhood_id)

    { district_id: [@districts, params[:district]], neighborhood_id: [@neighbourhoods, params[:neighbourhood]],
      sub_neighborhood_id: [@sub_neighbourhoods, params[:sub_neighbourhood]] }.each do |column, (areas, chosen)|
      name, id = areas.find { |area| area.second.to_s == chosen }
      @area_name, @chosen_area = name, { column => id } if id
    end
  end

  def load_employment_listing
    if user_signed_in? && @location.user_ids.include?(current_user.id)
      @employment_listing = EmploymentListing.unscoped.where(location_id: @location.id).find(params[:id])
    else
      @employment_listing = @location.employment_listings.find params[:id]
    end
  end

  def employment_listing_params
    params.require(:employment_listing).permit(:advantages, :application_deadline, :description, :locations, :number,
      :number_of_positions, :qualifications, :title, :employment_category_id,
      :cover_photo)
  end

  def set_location
    @location = Location.friendly.find(params[:location_id])
  end
end
