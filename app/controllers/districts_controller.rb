class DistrictsController < ApplicationController
  include PrismicController

  layout 'application_v_2'
  before_action :find_district, except: [:index, :homepage]
  load_and_authorize_resource :district, except: :homepage
  before_action :admin_breadcrumbs, only: [:index, :new, :create, :edit, :update]
  caches_page_for_visitors :homepage

  PER_PAGE = 20

  def index
    @search = District.ransack(params[:q])
    districts = @search.result.includes(:any_city, city: { municipality: { region: :province } }).order(:name, :id)

    @districts = districts.page(params[:page].to_s)
    # The last page is gone when the only district on it was deleted.
    @districts = districts.page(@districts.total_pages) if @districts.out_of_range?
    @neighborhood_counts, @business_counts = [:neighborhoods, :locations].map do |inside|
      District.joins(inside).where(id: @districts.map(&:id)).group(:id).count
    end
  end

  def show
  end

  def new
  end

  def edit
  end

  def create
    @district = District.new(district_params)
    if @district.save
      redirect_to districts_path, notice: 'The District was created successfully.'
    else
      render action: 'new'
    end
  end

  def update
    if @district.update(district_params)
      redirect_to districts_path, notice: 'The District was updated successfully.'
    else
      render action: 'edit'
    end
  end

  def destroy
    if @district.destroy
      redirect_to districts_path, notice: "#{@district.name.presence || 'The district'} was deleted."
    else
      redirect_to districts_path, alert: @district.errors.full_messages.to_sentence
    end
  end

  # FIXME Why is this homepage and not show?
  def homepage
    if !request.fullpath.include? "sitemap.xml"
      @documents = LandingSlide.for(key_district_prismic)
      @district = District.find_by_slug!(params[:district_route]) # no such district: "not found", not an error
      @city = @district.city
      @municipality = @city.municipality
      @cities = @city.municipality.cities
      @districts = @city.districts
      @neighborhoods = @district.neighborhoods

      @status_updates = @district.status_updates.where(statusable_type: 'Location')
      @news = @district.news_articles.where(newsable_type: "Location")
      @events = @district.events
      @media_attachments = @district.media_attachments
      @blog_entries = @district.blog_entries
      @products = @district.products
      @coupons = @district.coupons
      @services = @district.services

      if params[:search].present?
        search_community
      end

      if params[:market_id].present?
        filter_community
      end

      @status_updates = apply_order(@status_updates.where(statusable_type: 'Location')).limit(PER_PAGE)
      @events = apply_order(@events, direction: "desc", column: "starts_at").limit(PER_PAGE)
      @media_attachments = apply_order(@media_attachments).limit(PER_PAGE)
      @news = apply_order(@news).limit(PER_PAGE)
      @blog_entries = apply_order(@blog_entries).limit(PER_PAGE)
      @products = apply_order(@products).limit(PER_PAGE)
      @coupons = apply_order(@coupons).limit(PER_PAGE)
      @services = apply_order(@services).limit(PER_PAGE)
      add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
      add_breadcrumb @district.name
    else
        send_file("#{Rails.root}/public/sitemap.xml", filename: "sitemap.xml", type: "application/xml")
    end
    render layout: "application_v_2"
  end

  private

  # The district of the page looked at last is already in @district (set_up), and load_and_authorize_resource keeps what
  # it finds there: "Edit" and "Destroy" would take that one instead of the one clicked.
  def find_district
    @district = params[:id] ? District.friendly.find(params[:id]) : District.new
  end

  def admin_breadcrumbs
    add_breadcrumb 'Home', root_path
    return add_breadcrumb('Districts') if action_name == 'index'

    add_breadcrumb 'Districts', districts_path
    add_breadcrumb @district.new_record? ? 'New' : @district.admin_name
  end

  def key_district_prismic
    "#{params[:city_slug]}-#{params[:district_route]}"
  end

  def district_params
    params.require(:district).permit(:name, :city_id)
  end
end
