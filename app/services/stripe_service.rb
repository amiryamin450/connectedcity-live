class StripeService
  # Initializer
  def initialize(location: nil, user: nil, cart: nil, params: nil)
    if cart && params
      @cart = cart
      @params = params
    else
      @location = location
      @user = user
      @return_url = Rails.application.routes.url_helpers.edit_location_url(@location)
      @location.update_column(:payment_user_id, @user) if @user && @location.payment_user_id.nil?
      @account = stripe_account
    end
  end

  # Actions
  def create_account_link
    @account ||= create_stripe_account
    @location.update_column(:stripe_account_id, @account.id) unless @location.stripe_account_id
    created_account_link(@account)
  end

  def stripe_connect_status
    return nil if @account.nil?

    @account.try(:details_submitted)
  end

  def remove_stripe_account
    begin
      Stripe::Account.delete(@location.stripe_account_id) if @location.stripe_account_id
    rescue => exception
      nil
    end
    @location.update_column(:stripe_account_id, nil)
  end

  # Opens a payment at Stripe for the cart, or for one business in it. Nil when there is nothing to pay.
  def checkout
    @cart.list_items = query_list_items(@params[:location_id])
    return if @cart.list_items.empty?

    urls = Rails.application.routes.url_helpers

    Stripe::Checkout::Session.create(
      line_items: checkout_lines,
      client_reference_id: @cart.id.to_s,
      metadata: paid_for,
      success_url: urls.checkout_successful_cart_url(@cart) + '?session_id={CHECKOUT_SESSION_ID}',
      cancel_url: urls.cart_url(@cart),
      payment_method_types: ['card'],
      mode: 'payment',
      billing_address_collection: 'required',
      shipping_address_collection: {
        allowed_countries: ['US', 'CA'],
      }
    )
  end

  # The orders of the payment the buyer comes back from, one per business. A payment makes its orders only once: opening
  # its address again (a reload, an old link) gives the same ones. None when it isn't paid, or not a payment of this cart.
  def checkout_successful
    session_id = @params[:session_id].to_s
    return Order.none if session_id.blank?

    orders = Order.where(customer_id: @cart.user_id, checkout_session_id: session_id).order(:id)
    return orders if orders.exists?

    session = Stripe::Checkout::Session.retrieve(session_id)
    return Order.none unless session.status == 'complete' && session.payment_status == 'paid' && session.client_reference_id == @cart.id.to_s

    new_orders = []
    # The lock makes a page that is loaded twice at the same moment wait for the first one, which makes the orders.
    @cart.with_lock do
      new_orders = receipts_of(session).map { |seller_id, receipt| create_order(session, seller_id, receipt) } unless orders.exists?
    end
    @buyer_emailed = new_orders.map { |order| OrderMailer.send_for(order) }.all? if new_orders.any?

    orders.reload
  rescue Stripe::InvalidRequestError => e
    Rails.logger.error "Payment not found at Stripe for cart #{@cart.id}: #{e.message}"
    Order.none
  end

  # Whether the confirmation went out to the buyer just now.
  def buyer_emailed?
    !!@buyer_emailed
  end

  private

  def stripe_account
    if @location.stripe_account_id.present?
      Stripe::Account.retrieve(@location.stripe_account_id)
    else
      nil
    end
  end

  def create_stripe_account
    Stripe::Account.create({
      type: 'express',
      country: @location.country.country_code,
      email: @user.email,
      business_profile: {
        name: @location.name,
        support_phone: @location.phone,
        support_address: {
          city: @location,
          country: @location.country.country_code,
          line1: @location.address,
          postal_code: @location.postal_code,
          state: @location.province.province_code
        },
      },
      capabilities: {
        card_payments: {requested: true},
        transfers: {requested: true},
      },
    })
  end

  def created_account_link(stripe_account)
    Stripe::AccountLink.create({
      account: stripe_account.id,
      refresh_url: @return_url,
      return_url: @return_url,
      type: 'account_onboarding',
    }).try(:url)
  end

  # The whole cart, or only one shop's products
  def query_list_items(location_id=nil)
    return @cart.line_items if location_id.blank?

    @cart.line_items.where(location_id: Location.find_by_slug(location_id)&.id)
  end

  # What the buyer sees on Stripe's page: the products and the taxes, the same amounts as in the cart.
  def checkout_lines
    products = @cart.list_items.map { |item| checkout_line(item.product.name, item.price - item.discount, item.quantity) }
    taxes = [["PST #{@cart.tax_pst_format}%", @cart.tax_pst_price], ["GST #{@cart.tax_gst_format}%", @cart.tax_gst_price]]

    products + taxes.select { |_, amount| amount.positive? }.map { |name, amount| checkout_line(name, amount) }
  end

  def checkout_line(name, amount, quantity = 1)
    {
      quantity: quantity,
      price_data: {
        product_data: { name: name },
        unit_amount: (amount * 100).round,
        currency: 'cad'
      }
    }
  end

  # What is paid for, kept by Stripe with the payment. The orders are made from this: the cart can change while the buyer
  # is on Stripe's page. Stripe takes up to 50 texts of 500 characters, ten products always fit into one.
  def paid_for
    items = @cart.list_items.map { |item| [item.location_id, item.product_id, item.quantity, item.price, item.discount].join(':') }

    items.each_slice(10).with_index.to_h { |ten, i| ["items_#{i}", ten.join(',')] }.merge('PST' => @cart.tax_pst, 'GST' => @cart.tax_gst)
  end

  # The other way round: a receipt for every business in the payment.
  def receipts_of(session)
    paid = session.metadata.to_h.stringify_keys
    sold = paid.select { |key, _| key.start_with?('items_') }.values.flat_map { |ten| ten.split(',') }.map { |item| item.split(':') }
    names = Product.where(id: sold.map(&:second)).pluck(:id, :name).to_h
    tax_rates = paid.slice('PST', 'GST').transform_values(&:to_d)

    sold.group_by { |seller_id, *| seller_id.to_i }.transform_values do |items|
      items = items.map do |_, id, quantity, price, discount|
        { product_id: id.to_i, name: names[id.to_i] || 'Product no longer in the shop', quantity: quantity.to_i, price: price.to_d, discount: discount.to_d }
      end

      Order.receipt_for(items, tax_rates)
    end
  end

  def create_order(session, seller_id, receipt)
    order = Order.create!(
      status: :in_progress,
      payment_method: "visa/mc",
      customer: @cart.user,
      seller_id: seller_id,
      checkout_session_id: session.id,
      receipt: receipt,
      shipment_attributes: {
        status: :preparing,
        delivery_method: :pickup_in_store,
        shipping_name: session.shipping_details.name,
        shipping_address: session.shipping_details.address.to_json
      }
    )

    # Out of the cart, into the order
    receipt[:items].each do |item|
      @cart.line_items.where(product_id: item[:product_id]).update_all(paid: true, order_id: order.id, cart_id: nil, quantity: item[:quantity])
    end

    order
  end
end
