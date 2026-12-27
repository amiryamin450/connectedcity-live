class OrdersController < ApplicationController
  layout "application_v_2"

  before_action :authenticate_user
  before_action :load_order, except: [:index, :confirmed]

  rescue_from ActiveRecord::RecordNotFound, with: :order_not_found

  # "My Purchases": your own orders. Admins see everyone's.
  def index
    @orders = current_user.has_role?(:admin) ? Order.all : Order.where(customer_id: current_user.id)
  end

  def show
  end

  # "Order confirmed", after paying: your orders of that payment, one per business.
  def confirmed
    @orders = Order.where(customer_id: current_user.id, checkout_session_id: params[:payment].to_s).order(:id)
    redirect_to orders_url if @orders.empty?
  end

  def update
    respond_to do |format|
      if @order.update(order_params)
        format.html { redirect_to @order, notice: 'Order was successfully updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "show" }
        format.json { render json: @order.errors, status: :unprocessable_entity }
      end
    end
  end

  private

    def load_order
      @order ||= Order.find(params[:id])
      authorize! action_name.to_sym, @order
    end

    def order_not_found
      logger.error "Order with id:#{params[:id]} can't be found!"
      redirect_to orders_url
    end

    def order_params
      params.require(:order).permit(:status)
    end
end
