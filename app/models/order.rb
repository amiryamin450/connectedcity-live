class Order < ApplicationRecord
  belongs_to :customer, class_name: "User"
  # Optional: the business can be deleted while someone pays for its products, and the payment still needs its order.
  belongs_to :seller, class_name: "Location", optional: true
  has_many :line_items, dependent: :destroy
  has_one :shipment, dependent: :destroy

  accepts_nested_attributes_for :shipment

  # validates_presence_of :address, :name, :vertical_market_category_ids, :province_id, :country_id, :city_id, :district_id, :municipality_id, unless: :is_profile
  validates :number, :payment_method, presence: true
  # validates :number, length: { maximum: 20 }
  validates :number, uniqueness: { case_sensitive: false, message: "Order number must be unique!" }

  enum status: [ :in_progress, :ready, :completed, :in_dispute ]

  validates :payment_method, inclusion: { in: %w(visa/mc paypal g_pay), message: "%{value} is not a valid payment method" }

  before_validation :set_number, on: :create

  DEFAULT_NUMBER_LENGTH = 10

  # What was bought, as it was paid, for the "receipt" column: products and prices can change or disappear later.
  # items: [{ product_id:, name:, quantity:, price:, discount: }], tax_rates: { 'PST' => 0.07, 'GST' => 0.05 }
  def self.receipt_for(items, tax_rates)
    items = items.map { |item| item.merge(total: (item[:price] - item[:discount]) * item[:quantity]) }
    subtotal = items.sum { |item| item[:total] }
    taxes = tax_rates.select { |_, rate| rate.positive? }.map do |name, rate|
      { name: "#{name} #{'%.1f' % (rate * 100)}%", amount: (subtotal * rate).round(2) }
    end

    { items: items, subtotal: subtotal, taxes: taxes, total: subtotal + taxes.sum { |tax| tax[:amount] } }
  end

  # Locked until the order is saved: two buyers who pay at the same moment don't get the same number.
  def set_number
    self.number = Order.lock.maximum(:number).to_i + 1
  end

  # The business can have been deleted since the order.
  def seller_name
    seller&.name || 'This business is no longer on Connected City'
  end

  # Where the buyer gets the products: the address and phone, as far as the business shows them on its page.
  def pick_up_at
    [(seller.short_address if seller.show_address?), (seller.phone if seller.show_phone?)].compact_blank
  end

  def display_number
    number.to_s.rjust(DEFAULT_NUMBER_LENGTH, '0')
  end
end