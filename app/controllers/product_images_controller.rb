class ProductImagesController < ApplicationController
  # Photos of the old product gallery. They belong to a product, so to the managers of the product's business.
  before_action :authorize_product

  # GET /product_images
  # GET /product_images.json
  def index
    @product_images = ProductImage.all

    respond_to do |format|
      format.html
      format.json { render json: @product_images }
    end
  end

  # GET /product_images/1
  # GET /product_images/1.json
  def show
    @product_image = ProductImage.find(params[:id])

    respond_to do |format|
      format.html
      format.json { render json: @product_image }
    end
  end

  # GET /product_images/new
  # GET /product_images/new.json
  def new
    @product_image = ProductImage.new

    respond_to do |format|
      format.html 
      format.json { render json: @product_image }
    end
  end

  # GET /product_images/1/edit
  def edit
    @product_image = ProductImage.find(params[:id])
  end

  # POST /product_images
  # POST /product_images.json
  def create
    @product_image = ProductImage.new(product_image_params)

    respond_to do |format|
      if @product_image.save
        format.html { redirect_to @product_image, notice: 'Product image was successfully created.' }
        format.json { render json: @product_image, status: :created, location: @product_image }
      else
        format.html { render action: "new" }
        format.json { render json: @product_image.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /product_images/1
  # PUT /product_images/1.json
  def update
    @product_image = ProductImage.find(params[:id])

    respond_to do |format|
      if @product_image.update(product_image_params)
        format.html { redirect_to @product_image, notice: 'Product image was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @product_image.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /product_images/1
  # DELETE /product_images/1.json
  def destroy
    @product_image = ProductImage.find(params[:id])
    @product_image.destroy

    respond_to do |format|
      format.html { redirect_to product_images_url }
      format.json { head :no_content }
    end
  end

  def upload_images
    @product_image = ProductImage.new(convert_params[:product_image])
    respond_to do |format|
      if @product_image.save
        format.html { redirect_to @product_image, notice: 'Product image was successfully created.' }
        format.json { render json: {files: [@product_image.to_jq_upload]}, status: :created, location: @product_image }
      else
        format.html { render action: "new" }
        format.json { render json: @product_image.errors, status: :unprocessable_entity }
      end
    end
  end

  def convert_params
    params[:product_image][:image] = params[:product_image][:image][0]
    params
  end

  private

  def authorize_product
    product = params[:id] ? ProductImage.find(params[:id]).product : Product.find_by(id: params.dig(:product_image, :product_id))
    authorize! :update, product
  end

  def product_image_params
    params.require(:product_image).permit(:product_id, :image)
  end
end
