class BrandsController < ApplicationController
  layout 'application_v_2'

  before_action :find_brand, only: [:show]
  load_and_authorize_resource find_by: :slug, except: [:autocomplete]
  before_action :admin_breadcrumbs, only: [:index, :new, :create, :edit, :update]

  # GET /brands
  # GET /brands.json
  def index
    @search = Brand.ransack(params[:q])
    brands = @search.result.order(:name, :id)

    @brands = brands.page(params[:page].to_s)
    # The last page is gone when the only brand on it was deleted.
    @brands = brands.page(@brands.total_pages) if @brands.out_of_range?
    @business_counts = Brand.business_counts(@brands.map(&:id))

    respond_to do |format|
      format.html
      format.json { render json: @brands.where("name like ?", "%#{params[:q]}%")  }
    end
  end

  def autocomplete
    @brands = Brand
    respond_to do |format|
      format.json { render json: @brands.where("name like ?", "%#{params[:q]}%")  }
    end
  end

  # GET /brands/1
  # GET /brands/1.json
  def show
    add_breadcrumb 'Home', root_path
    add_breadcrumb @brand.name

    respond_to do |format|
      format.html
      format.json { render json: @brand }
    end
  end

  # GET /brands/new
  # GET /brands/new.json
  def new
    @brand = Brand.new

    respond_to do |format|
      format.html 
      format.json { render json: @brand }
    end
  end

  # GET /brands/1/edit
  def edit
  end

  # POST /brands
  # POST /brands.json
  def create
    @brand = Brand.new(brand_params)

    respond_to do |format|
      if @brand.save
        format.html { redirect_to @brand, notice: 'Brand was successfully created.' }
        format.json { render json: @brand, status: :created, location: @brand }
      else
        format.html { render action: "new" }
        format.json { render json: @brand.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /brands/1
  # PUT /brands/1.json
  def update
    respond_to do |format|
      if @brand.update(brand_params)
        format.html { redirect_to @brand, notice: 'Brand was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @brand.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /brands/1
  # DELETE /brands/1.json
  def destroy
    respond_to do |format|
      if @brand.destroy
        format.html { redirect_to brands_url, notice: "#{@brand.name} was deleted." }
        format.json { head :no_content }
      else
        format.html { redirect_to brands_url, alert: @brand.errors.full_messages.to_sentence }
        format.json { render json: @brand.errors, status: :unprocessable_entity }
      end
    end
  end

  private

  def admin_breadcrumbs
    add_breadcrumb 'Home', root_path
    return add_breadcrumb('Brands') if action_name == 'index'

    add_breadcrumb 'Brands', brands_path
    add_breadcrumb @brand.name_in_database || 'New'
  end

  def brand_params
    params.require(:brand).permit(:description, :name, :slug, :logo, :website_url, :home_page_image)
  end

  def find_brand
    @brand = Brand.friendly.find(params[:id])
  end
end
