class CartsController < ApplicationController
  layout "application_v_2"

  before_action :authenticate_user
  before_action :find_cart, except: [:new, :create]

  rescue_from ActiveRecord::RecordNotFound, with: :invalid_cart
  # GET /carts
  # GET /carts.json
  def index
    redirect_to @cart, notice: 'Cart was successfully cleared.'
  end

  # GET /carts/1
  # GET /carts/1.json
  def show
    if params[:slug].present? && params[:slug] == 'back'
      redirect_to @cart
      return
    end

    location_id = nil
    if params[:slug].present?
      location = Location.find_by_slug(params[:slug])
      location_id = location&.id
    end

    if location_id.present?
      if location_id.present?
        @back_url = "/carts/#{@cart.id}?slug=back"
        list_items = @cart.line_items.where(location_id: location_id)
        @cart.list_items = list_items
        results = list_items.group_by { |item| item.location_id.itself }.values
      else
        @back_url = session[:return_to]
        list_items = @cart.line_items
        @cart.list_items = list_items
        results = list_items.group_by { |item| item.location_id.itself }.values
      end
      @line_items = results.map do |line_item|
        line_item.map do |item|
          {
            line_item: item,
            product: item.product,
            total_price: item.total_price,
            location: item.location,
            location_name: item.location_name,
            location_slug: item.location_slug,
            name_slug: item.name_slug,
          }
        end
      end

      respond_to do |format|
        format.js { render 'show' }
      end
    else
      @back_url = URI(request.referer || '').path
      session[:return_to] = URI(request.referer || '').path
      list_items = @cart.line_items
      @cart.list_items = list_items
      results = @cart.line_items.group_by { |item| item.location_id.itself }.values
      @line_items = results.map do |line_item|
        line_item.map do |item|
          {
            line_item: item,
            product: item.product,
            total_price: item.total_price,
            location: item.location,
            location_name: item.location_name,
            location_slug: item.location_slug,
            name_slug: item.name_slug,
          }
        end
      end

      respond_to do |format|
        format.html
        format.json { render json: @line_items }
      end
    end
  end

  # GET /carts/new
  # GET /carts/new.json
  def new
    @cart = Cart.new

    respond_to do |format|
      format.html 
      format.json { render json: @cart }
    end
  end

  # GET /carts/1/edit
  def edit
    @back_url = URI(request.referer || '').path
    @line_items = @cart.line_items.group_by { |item| item.location_id.itself }.values
  end

  # POST /carts
  # POST /carts.json
  def create
    @cart = Cart.new(cart_params)

    respond_to do |format|
      if @cart.save
        format.html { redirect_to @cart, notice: 'Cart was successfully created.' }
        format.json { render json: @cart, status: :created, location: @cart }
      else
        format.html { render action: "new" }
        format.json { render json: @cart.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /carts/1
  # PUT /carts/1.json
  def update
    respond_to do |format|
      if @cart.update(cart_params)
        format.html { redirect_to @cart, notice: 'Cart was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @cart.errors, status: :unprocessable_entity }
      end
    end
  end

  def clear
    if params[:location_id].present?
      @back_url = session[:return_to]
      items = @cart.line_items.where(location_id: params[:location_id])
      items.destroy_all
      list_items = @cart.line_items
      @cart.list_items = list_items
      results = list_items.group_by { |item| item.location_id.itself }.values
    else
      @cart.line_items.delete_all
      @cart.list_items = []
      results = []
    end
      @line_items = results.map do |line_item|
        line_item.map do |item|
          {
            line_item: item,
            product: item.product,
            total_price: item.total_price,
            location: item.location,
            location_name: item.location_name,
            location_slug: item.location_slug,
            name_slug: item.name_slug,
          }
        end
      end

    respond_to do |format|
      format.js { render 'clear' }
    end
  end

  # DELETE /carts/1
  # DELETE /carts/1.json
  def destroy
    @cart.destroy

    respond_to do |format|
      format.html { redirect_to carts_url }
      format.json { head :no_content }
    end
  end

  # On to Stripe's page, where the buyer pays
  def checkout
    checkout_session = StripeService.new(cart: @cart, params: params).checkout
    return redirect_to(cart_url(@cart), alert: 'There is nothing to pay for in your cart.') if checkout_session.nil?

    redirect_to checkout_session.url, allow_other_host: true
  rescue Stripe::StripeError => e
    logger.error "Stripe's page for cart #{@cart.id} couldn't be opened: #{e.message}"
    redirect_to cart_url(@cart), alert: "The payment page couldn't be opened, so nothing was charged. Please try again in a moment."
  end

  # Back from Stripe's page
  def checkout_successful
    payment = StripeService.new(cart: @cart, params: params)

    if payment.checkout_successful.any?
      flash[:notice] = "We've emailed your receipt to #{current_user.email}." if payment.buyer_emailed?
      redirect_to confirmed_orders_path(payment: params[:session_id])
    else
      redirect_to cart_url(@cart), alert: "We couldn't confirm this payment, so no order was placed. If your card was charged, please contact us before you pay again."
    end
  end

  private

    def find_cart
      @cart = current_user.cart
    end

    def invalid_cart
      logger.error "Attempt to access invalid cart #{params[:id]}"
      redirect_to root_url, notice: 'Invalid cart'
    end

    def cart_params
      params.require(:cart).permit(:line_items_attributes)
    end
end
