# Which Stripe payment an order comes from (a payment makes one order per business, never a second one), and what was
# bought, as it was paid. Orders from before have neither.
class AddPaymentAndReceiptToOrders < ActiveRecord::Migration[7.0]
  def change
    add_column :orders, :checkout_session_id, :string, collation: 'utf8mb4_bin' # Stripe's numbers tell A from a
    add_column :orders, :receipt, :json
    add_index :orders, [:checkout_session_id, :seller_id], unique: true
  end
end
