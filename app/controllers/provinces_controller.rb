class ProvincesController < ApplicationController
  load_and_authorize_resource find_by: :slug

  # GET /provinces
  # GET /provinces.json
  def index
    @provinces = Province.all

    respond_to do |format|
      format.html
      format.json { render json: @provinces }
    end
  end

  # GET /provinces/1
  # GET /provinces/1.json
  def show
    respond_to do |format|
      format.html
      format.json { render json: @province }
    end
  end

  # GET /provinces/new
  # GET /provinces/new.json
  def new
    @province = Province.new

    respond_to do |format|
      format.html 
      format.json { render json: @province }
    end
  end

  # GET /provinces/1/edit
  def edit
  end

  # POST /provinces
  # POST /provinces.json
  def create
    @province = Province.new(province_params)

    respond_to do |format|
      if @province.save
        format.html { redirect_to @province, notice: 'State or province was successfully created.' }
        format.json { render json: @province, status: :created, location: @province }
      else
        format.html { render action: "new" }
        format.json { render json: @province.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /provinces/1
  # PUT /provinces/1.json
  def update
    respond_to do |format|
      if @province.update(province_params)
        format.html { redirect_to @province, notice: 'State or province was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @province.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /provinces/1
  # DELETE /provinces/1.json
  def destroy
    @province.destroy

    respond_to do |format|
      format.html { redirect_to provinces_url, alert: @province.errors.full_messages.to_sentence.presence }
      format.json { head :no_content }
    end
  end

  private

  def province_params
    params.require(:province).permit(:name, :abbr, :country_id, :country_code, :country_name, :province_code)
  end
end
