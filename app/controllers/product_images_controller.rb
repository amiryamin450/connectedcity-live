class ProductImagesController < ApplicationController
  # Photos of the old product gallery. They belong to a product, so to the managers of the product's business.
  before_action :authorize_product

  # POST /product_images.json
  def create
    @product_image = ProductImage.new(product_image_params)

    respond_to do |format|
      if @product_image.save
        format.json { render json: @product_image, status: :created, location: @product_image }
      else
        format.json { render json: @product_image.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /product_images/1.json
  def destroy
    @product_image = ProductImage.find(params[:id])
    @product_image.destroy

    respond_to do |format|
      format.json { head :no_content }
    end
  end

  # POST /product_images/upload_images.json
  def upload_images
    @product_image = ProductImage.new(convert_params[:product_image])
    respond_to do |format|
      if @product_image.save
        format.json { render json: {files: [@product_image.to_jq_upload]}, status: :created, location: @product_image }
      else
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
