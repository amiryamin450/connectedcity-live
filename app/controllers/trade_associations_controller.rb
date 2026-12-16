class TradeAssociationsController < ApplicationController
  layout "application_v_2"

  # before_action :find_trade_association, only: [:show]
  load_and_authorize_resource find_by: :slug
  caches_page_for_visitors :show

  # GET /trade_associations
  # GET /trade_associations.json
  def index
    @trade_associations = TradeAssociation.all

    respond_to do |format|
      format.html
      format.json { render json: @trade_associations }
    end
  end

  # GET /trade_associations/1
  # GET /trade_associations/1.json
  def show
    @status_updates = @trade_association.status_updates + @trade_association.vertical_market_status_updates
    @events = @trade_association.vertical_market_events
    @news = @trade_association.vertical_market_news_articles
    @media_attachments = @trade_association.vertical_market_media_attachments
    @blog_entries = @trade_association.vertical_market_blog_entries
    @products = @trade_association.vertical_market_products
    @coupons = @trade_association.vertical_market_coupons
    @services = @trade_association.vertical_market_services

    respond_to do |format|
      format.html
      format.json { render json: @trade_association }
    end
  end

  # GET /trade_associations/new
  # GET /trade_associations/new.json
  def new
    @trade_association = TradeAssociation.new

    respond_to do |format|
      format.html
      format.json { render json: @trade_association }
    end
  end

  # GET /trade_associations/1/edit
  def edit
    # @trade_association = TradeAssociation.find(params[:id])
  end

  # POST /trade_associations
  # POST /trade_associations.json
  def create
    @trade_association = TradeAssociation.new(trade_association_params)

    respond_to do |format|
      if @trade_association.save
        format.html { redirect_to @trade_association, notice: 'Trade association was successfully created.' }
        format.json { render json: @trade_association, status: :created, location: @trade_association }
      else
        format.html { render action: "new" }
        format.json { render json: @trade_association.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /trade_associations/1
  # PUT /trade_associations/1.json
  def update
    # @trade_association = TradeAssociation.find(params[:id])

    respond_to do |format|
      if @trade_association.update(trade_association_params)
        format.html { redirect_to @trade_association, notice: 'Trade association was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @trade_association.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /trade_associations/1
  # DELETE /trade_associations/1.json
  def destroy
    # @trade_association = TradeAssociation.find(params[:id])
    @trade_association.destroy

    respond_to do |format|
      format.html { redirect_to trade_associations_url }
      format.json { head :no_content }
    end
  end

  private

  def trade_association_params
    params.require(:trade_association).permit(:description, :name, :slug, :website_url,
      :city, :province, :home_page_image, :logo, :city, :province,
      :city_id, :province_id, :status_updates_attributes)
  end

  def find_trade_association
    @trade_association = TradeAssociation.friendly.find(params[:id])
  end
end
