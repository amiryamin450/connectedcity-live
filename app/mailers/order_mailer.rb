class OrderMailer < ActionMailer::Base
  default from: 'Connected City <donotreply@connectedcity.com>'

  CONNECTED_CITY = 'gtaylor@connectedcity.com'

  # Tells the buyer, the business (its own address, or its managers if it has none) and Connected City about an order.
  # An address that can't be reached doesn't stop the others. True when the buyer's email went out.
  def self.send_for(order)
    seller = order.seller
    business = seller&.email.present? ? [seller.email] : seller&.users.to_a.map(&:email)

    [order.customer.email, *business, CONNECTED_CITY].uniq(&:downcase).map { |email| send_to(email, order) }.first
  end

  def self.send_to(email, order)
    order_created(email, order).deliver_now
    true
  rescue StandardError => e
    Rails.logger.error "An email about order #{order.display_number} couldn't be sent. #{e.class}: #{e.message}"
    false
  end
  private_class_method :send_to

  def order_created(recipient_email, order)
    @order = order
    @seller = order.seller
    @to_buyer = recipient_email == order.customer.email
    subject = @to_buyer ? "e-Receipt – Order ##{order.display_number}" : "New order ##{order.display_number} – #{order.seller_name}"

    mail(to: recipient_email, subject: subject)
  end
end
