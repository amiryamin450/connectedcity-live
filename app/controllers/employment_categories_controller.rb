class EmploymentCategoriesController < ApplicationController
  layout 'application_v_2'

  load_and_authorize_resource find_by: :slug
  before_action :admin_breadcrumbs, only: [:index, :new, :create, :edit, :update]

  # GET /employment_categories
  # GET /employment_categories.json
  def index
    @employment_categories = EmploymentCategory.order(:name)
    @job_counts = EmploymentCategory.open_job_counts

    respond_to do |format|
      format.html
      format.json { render json: @employment_categories }
    end
  end

  # GET /employment_categories/1
  # GET /employment_categories/1.json
  def show
    # @employment_category = EmploymentCategory.find(params[:id])
    # Not the jobs whose business is gone.
    @employment_listings = @employment_category.employment_listings.joins(:location).includes(:location).order(id: :desc).page(params[:page].to_s).per(48)

    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, root_path
    add_breadcrumb 'Employment Opportunities', employment_opportunity_path
    add_breadcrumb @employment_category.name

    respond_to do |format|
      format.html
      format.json { render json: @employment_category }
    end
  end

  # GET /employment_categories/new
  # GET /employment_categories/new.json
  def new
    @employment_category = EmploymentCategory.new

    respond_to do |format|
      format.html 
      format.json { render json: @employment_category }
    end
  end

  # GET /employment_categories/1/edit
  def edit
    # @employment_category = EmploymentCategory.find(params[:id])
  end

  # POST /employment_categories
  # POST /employment_categories.json
  def create
    @employment_category = EmploymentCategory.new(employment_category_params)

    respond_to do |format|
      if @employment_category.save
        format.html { redirect_to employment_categories_url, notice: 'Employment category was successfully created.' }
        format.json { render json: @employment_category, status: :created, location: @employment_category }
      else
        format.html { render action: "new" }
        format.json { render json: @employment_category.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /employment_categories/1
  # PUT /employment_categories/1.json
  def update
    # @employment_category = EmploymentCategory.find(params[:id])

    respond_to do |format|
      if @employment_category.update(employment_category_params)
        format.html { redirect_to employment_categories_url, notice: 'Employment category was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @employment_category.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /employment_categories/1
  # DELETE /employment_categories/1.json
  def destroy
    # @employment_category = EmploymentCategory.find(params[:id])

    respond_to do |format|
      if @employment_category.destroy
        format.html { redirect_to employment_categories_url, notice: "#{@employment_category.name} was deleted." }
        format.json { head :no_content }
      else
        format.html { redirect_to employment_categories_url, alert: @employment_category.errors.full_messages.to_sentence }
        format.json { render json: @employment_category.errors, status: :unprocessable_entity }
      end
    end
  end

  private

  def admin_breadcrumbs
    add_breadcrumb 'Home', root_path
    return add_breadcrumb('Employment Categories') if action_name == 'index'

    add_breadcrumb 'Employment Categories', employment_categories_path
    add_breadcrumb @employment_category.name_in_database || 'New'
  end

  def employment_category_params
    params.require(:employment_category).permit(:name, :slug)
  end
end
