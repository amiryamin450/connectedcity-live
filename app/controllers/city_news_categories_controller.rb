class CityNewsCategoriesController < ApplicationController
  layout 'application_v_2'

  load_and_authorize_resource find_by: :slug
  before_action :admin_breadcrumbs, only: [:index, :new, :create, :edit, :update]

  # GET /city_news_categories
  # GET /city_news_categories.json
  def index
    @city_news_categories = CityNewsCategory.order(:name)
    @article_counts = CityNewsCategory.article_counts

    respond_to do |format|
      format.html
      format.json { render json: @city_news_categories }
    end
  end

  # GET /city_news_categories/1
  # GET /city_news_categories/1.json
  def show
    add_breadcrumb 'Home', root_path
    add_breadcrumb 'City News', city_guide_path('vancouver', 'news')
    add_breadcrumb @city_news_category.name

    respond_to do |format|
      format.html
      format.json { render json: @city_news_category }
    end
  end

  # GET /city_news_categories/new
  # GET /city_news_categories/new.json
  def new
    @city_news_category = CityNewsCategory.new(heading_color: '#10375c') # the site's dark blue

    respond_to do |format|
      format.html 
      format.json { render json: @city_news_category }
    end
  end

  # GET /city_news_categories/1/edit
  def edit
    # @city_news_category = CityNewsCategory.find(params[:id])
  end

  # POST /city_news_categories
  # POST /city_news_categories.json
  def create
    @city_news_category = CityNewsCategory.new(city_news_category_params)

    respond_to do |format|
      if @city_news_category.save
        format.html { redirect_to city_news_categories_url, notice: 'City news category was successfully created.' }
        format.json { render json: @city_news_category, status: :created, location: @city_news_category }
      else
        format.html { render action: "new" }
        format.json { render json: @city_news_category.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /city_news_categories/1
  # PUT /city_news_categories/1.json
  def update
    # @city_news_category = CityNewsCategory.find(params[:id])

    respond_to do |format|
      if @city_news_category.update(city_news_category_params)
        format.html { redirect_to city_news_categories_url, notice: 'City news category was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @city_news_category.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /city_news_categories/1
  # DELETE /city_news_categories/1.json
  def destroy
    # @city_news_category = CityNewsCategory.find(params[:id])

    respond_to do |format|
      if @city_news_category.destroy
        format.html { redirect_to city_news_categories_url, notice: "#{@city_news_category.name} was deleted." }
        format.json { head :no_content }
      else
        format.html { redirect_to city_news_categories_url, alert: @city_news_category.errors.full_messages.to_sentence }
        format.json { render json: @city_news_category.errors, status: :unprocessable_entity }
      end
    end
  end

  private

  def admin_breadcrumbs
    add_breadcrumb 'Home', root_path
    return add_breadcrumb('City News Categories') if action_name == 'index'

    add_breadcrumb 'City News Categories', city_news_categories_path
    add_breadcrumb @city_news_category.name_in_database || 'New'
  end

  def city_news_category_params
    params.require(:city_news_category).permit(:name, :slug, :heading_color)
  end
end
