class ClassifiedListingsController < ApplicationController
  layout 'application_v_2'

  before_action :authenticate_user!, only: :index
  before_action :load_classified_listing, only: [:show, :edit, :update, :destroy]
  load_and_authorize_resource

  # GET /classified_listings
  # "Manage Classified Listings": your own ads, also the ones that are switched off.
  def index
    @classified_listings = ClassifiedListing.unscoped.where(user_id: current_user.id).order(id: :desc)
  end

  # GET /classifieds
  # The newest ads of every category, or what matches the city, the category and the words somebody chose.
  def guide
    @vertical_market_classifieds = VerticalMarket.find_by_slug('classifieds')
    @categories = ClassifiedCategory.order(:name).to_a
    @cities = City.unscoped.where(id: ClassifiedListing.select(:city_id)).order(:csdname).pluck(:csdname, :id)

    @category = @categories.find { |category| category.slug == params[:category] }
    @city_name, city_id = @cities.find { |_, id| id.to_s == params[:city] }
    @words = params[:search].to_s.strip

    ads = ClassifiedListing.with_words(@words)
    ads = ads.where(city_id: city_id) if city_id
    ads = ads.where(classified_category_id: @category.id) if @category
    # Of one category up to 120. Of every category the newest 12: "See All" has the rest.
    ranked = ads.select('classified_listings.id, ROW_NUMBER() OVER (PARTITION BY classified_category_id ORDER BY id DESC) AS nth')
    newest = ClassifiedListing.unscoped.from(ranked, :ranked).where('nth <= ?', @category ? 120 : 12).pluck('ranked.id')
    @ads = ClassifiedListing.where(id: newest).includes(:classified_images, :place).order(id: :desc).group_by(&:classified_category_id)
  end

  # GET /classified_listings/1
  def show
    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
    add_breadcrumb 'Classifieds', classifieds_path
    # Without a category: a switched-off ad whose category was deleted.
    if (category = @classified_listing.classified_category)
      add_breadcrumb category.name, classified_category_path(category)
    end
    add_breadcrumb @classified_listing.title
  end

  # GET /classified_listings/new
  def new
    @classified_listing = ClassifiedListing.new(active: true)
  end

  # GET /classified_listings/1/edit
  def edit
  end

  # POST /classified_listings
  # CanCanCan has built the ad from the form, with its photos.
  def create
    @classified_listing.user_id = current_user.id

    if @classified_listing.save
      redirect_to @classified_listing, notice: 'Classified listing was successfully created.'
    else
      render action: 'new'
    end
  end

  # PUT /classified_listings/1
  def update
    if @classified_listing.update(classified_listing_params)
      redirect_to @classified_listing, notice: 'Classified listing was successfully updated.'
    else
      render action: 'edit'
    end
  end

  # DELETE /classified_listings/1
  def destroy
    @classified_listing.destroy
    redirect_to classified_listings_url
  end

  private

  # An ad that's switched off opens only for the people who can switch it on again.
  def load_classified_listing
    @classified_listing = ClassifiedListing.unscoped.find(params[:id])
    raise ActiveRecord::RecordNotFound unless @classified_listing.active || can?(:update, @classified_listing)
  end

  def classified_listing_params
    params.require(:classified_listing).permit(:condition, :description, :price_cents, :title, :price, :classified_category_id, :address,
      :address_1, :city_id, :province_id, :postal_code, :neighborhood_id, :active, new_images: [], classified_images_attributes: [:id, :_destroy])
  end
end
