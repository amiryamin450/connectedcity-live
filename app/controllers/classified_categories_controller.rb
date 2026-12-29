class ClassifiedCategoriesController < ApplicationController
  layout 'application_v_2'

  load_and_authorize_resource find_by: :slug
  before_action :admin_breadcrumbs, only: [:index, :new, :create, :edit, :update]

  # GET /classified_categories
  # GET /classified_categories.json
  def index
    @classified_categories = ClassifiedCategory.order(:name)
    @ad_counts = ClassifiedCategory.ad_counts

    respond_to do |format|
      format.html
      format.json { render json: @classified_categories }
    end
  end

  # GET /classified_categories/1
  # GET /classified_categories/1.json
  def show
    # @classified_category = ClassifiedCategory.find(params[:id])
    @classified_listings = @classified_category.classified_listings.includes(:classified_images, :place).order(id: :desc).page(params[:page].to_s).per(48)

    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
    add_breadcrumb 'Classifieds', classifieds_path
    add_breadcrumb @classified_category.name

    respond_to do |format|
      format.html
      format.json { render json: @classified_category }
    end
  end

  # GET /classified_categories/new
  # GET /classified_categories/new.json
  def new
    @classified_category = ClassifiedCategory.new

    respond_to do |format|
      format.html 
      format.json { render json: @classified_category }
    end
  end

  # GET /classified_categories/1/edit
  def edit
    # @classified_category = ClassifiedCategory.find(params[:id])
  end

  # POST /classified_categories
  # POST /classified_categories.json
  def create
    @classified_category = ClassifiedCategory.new(classified_category_params)

    respond_to do |format|
      if @classified_category.save
        format.html { redirect_to classified_categories_url, notice: 'Classified category was successfully created.' }
        format.json { render json: @classified_category, status: :created, location: @classified_category }
      else
        format.html { render action: "new" }
        format.json { render json: @classified_category.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /classified_categories/1
  # PUT /classified_categories/1.json
  def update
    # @classified_category = ClassifiedCategory.find(params[:id])

    respond_to do |format|
      if @classified_category.update(classified_category_params)
        format.html { redirect_to classified_categories_url, notice: 'Classified category was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @classified_category.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /classified_categories/1
  # DELETE /classified_categories/1.json
  def destroy
    # @classified_category = ClassifiedCategory.find(params[:id])

    respond_to do |format|
      if @classified_category.destroy
        format.html { redirect_to classified_categories_url, notice: "#{@classified_category.name} was deleted." }
        format.json { head :no_content }
      else
        format.html { redirect_to classified_categories_url, alert: @classified_category.errors.full_messages.to_sentence }
        format.json { render json: @classified_category.errors, status: :unprocessable_entity }
      end
    end
  end

  private

  def admin_breadcrumbs
    add_breadcrumb 'Home', root_path
    return add_breadcrumb('Classified Categories') if action_name == 'index'

    add_breadcrumb 'Classified Categories', classified_categories_path
    add_breadcrumb @classified_category.name_in_database || 'New'
  end

  def classified_category_params
    params.require(:classified_category).permit(:name, :slug)
  end
end
