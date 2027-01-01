class UserController < ApplicationController
  before_action :authenticate_user!

  load_and_authorize_resource except: [:release_coupon, :coupons]
  before_action :admin_breadcrumbs, only: [:index, :new, :create, :edit, :update]

  layout 'application_v_2'

  # The accounts, for admins.
  def index
    @users = User.order(:first_name, :last_name, :id).page(params[:page].to_s)
    @admin_ids = User.with_role(:admin).ids
  end

  def show
    @user = User.find(params[:id])
    @location = @user.profile
    @media_attachments = @location.media_attachments.order('created_at DESC').limit(20)
    @status_updates = @location.status_updates

    if params[:edit].present?
      if @location.is_profile
        if params[:edit].to_s == "true"
          redirect_to edit_citizen_path(@location.slug) and return
        else
          redirect_to show_citizen_path(@location.slug) and return
        end
      else
        redirect_to edit_location_path(@location)
      end
    else
      respond_to do |format|
        format.html { render layout: 'application_v_2' }
        format.json { render json: @user }
      end
    end
  end

  def new
  end

  # CanCanCan has filled the new user in from the form.
  def create
    if save_user
      redirect_to user_index_path, saved_notice('was added')
    else
      render action: 'new'
    end
  end

  def edit
  end

  def update
    @user.assign_attributes(user_params)
    if save_user
      bypass_sign_in(@user) if @user == current_user # a new password would sign them out
      redirect_to user_index_path, saved_notice('was updated')
    else
      render action: 'edit'
    end
  end

  def destroy
    if @user == current_user
      redirect_to user_index_path, alert: "You can't delete yourself."
    else
      @user.destroy
      redirect_to user_index_path, notice: "#{@user.name_or_email} was deleted."
    end
  end

  def bulk_delete
    deleted = User.where(id: params[:user_ids]).where.not(id: current_user.id).destroy_all
    redirect_to user_index_path, notice: "#{helpers.pluralize(deleted.size, 'user')} #{deleted.one? ? 'was' : 'were'} deleted."
  end

  def autocomplete
  end

  def make_admin
    @user.add_role :admin
    redirect_to user_index_path, notice: "#{@user.name_or_email} is a site admin now."
  end

  def remove_admin
    if @user == current_user
      redirect_to user_index_path, alert: "You can't remove your own admin rights."
    else
      @user.remove_role :admin
      redirect_to user_index_path, notice: "#{@user.name_or_email} is no longer a site admin."
    end
  end

  def favorites
    if params[:name].present?
      @vertical_market = VerticalMarket.find_by(slug: params[:name])
      @vertical_markets = [@vertical_market].compact
    else
      @vertical_markets = VerticalMarket.where(ancestry_depth: 0)
    end

    @user = User.find(params[:id])

    filter_ids = []
    if params[:name].present? && params[:name] == 'associations'
      slug = @user.name.presence || @user.email.presence
      location = Location.unscoped.find_by(slug: slug.parameterize) || @user.profile
      @trade_associations = location&.trade_associations

      vertical_market_location_ids = []
      @trade_associations.each do |association|
        vertical_market_location_ids << association.vertical_market_location_ids
      end if @trade_associations.present?

      filter_ids = vertical_market_location_ids.flatten.uniq
    else
      vm_slugs = []
      @vertical_markets.each do |vm|
        vm_slugs << vm.slug
        vm_slugs << vm.children.pluck(:slug) if vm.has_children?
      end
      vm_slugs = vm_slugs.flatten.uniq

      favorites = Favorite.where(user_id: params[:id]).where(category: vm_slugs)
      filter_ids = favorites.pluck(:location_id)
    end

    @status_updates = StatusUpdate.where(statusable_id: filter_ids).order("created_at DESC")
    @events = Event.where(location_id: filter_ids).order("created_at DESC")
    @media_attachments = MediaAttachment.where(attachable_id: filter_ids).order("created_at DESC")
    @products = Product.where(location_id: filter_ids).order("created_at DESC")
    @services = Service.where(location_id: filter_ids).order("created_at DESC")
    @news_articles = NewsArticle.where(newsable_id: filter_ids).order("created_at DESC")
    @blog_entries = BlogEntry.where(bloggable_id: filter_ids).order("created_at DESC")
    @coupons = Coupon.where(location_id: filter_ids).order("created_at DESC")

    @locations = Location.where(id: filter_ids)

    location_ids = Favorite.where(user_id: params[:id]).pluck(:location_id).compact
    @friend_locations = Location.unscoped.joins(:vertical_market_categories).where("locations.id IN (?)", location_ids).where("vertical_market_categories.name = ?", "ConnectedCitizen")

    respond_to do |format|
      format.html { render layout: 'application_v_2' }
    end
  end

  def coupons
    @coupons = current_user.coupons.where('redemptions.redeemed' => false)
  end

  def release_coupon
    redemption = current_user.redemptions.find(params[:id])
    redemption.destroy
    redirect_to coupons_user_path(current_user)
  end

  def update_profile
    @location = current_user.profile
    @location.logo = params[:location][:logo] if params[:location][:logo].present?
    @location.cover_photo = params[:location][:cover_photo] if params[:location][:cover_photo].present?

    if @location.save
      flash[:success] = "Profile updated"
    else
      flash[:error] = "Failed to update profile"
    end

    redirect_to edit_user_registration_path
  end

  private

  def admin_breadcrumbs
    add_breadcrumb 'Home', root_path
    return add_breadcrumb('Users') if action_name == 'index'

    add_breadcrumb 'Users', user_index_path
    @shown_name = @user.name_or_email # as saved, before what the form changes
    add_breadcrumb @user.new_record? ? 'New' : @shown_name
  end

  def user_params
    fields = params.require(:user).permit(:first_name, :last_name, :email, :phone_number, :password, :password_confirmation)
    # Two empty boxes on the edit form: the password stays.
    keep_password = action_name == 'update' && fields.values_at(:password, :password_confirmation).all?(&:blank?)
    keep_password ? fields.except(:password, :password_confirmation) : fields
  end

  # An account is saved before its email goes out, so a mail server that refuses must not look like a failure.
  def save_user
    @user.save
  rescue Net::SMTPError, Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError => e
    logger.error "The confirmation email for user #{@user.id} wasn't sent: #{e.class}"
    @email_refused = true
  end

  # A new address only counts once the link in the email to it was opened.
  def saved_notice(what)
    if @user.previously_new_record?
      address = @user.email
      then_what = 'They can sign in'
    elsif @user.saved_change_to_unconfirmed_email?
      address = @user.unconfirmed_email
      then_what = 'The new address counts'
    end

    if @email_refused
      { alert: "#{@user.name_or_email} #{what}, but the email to #{address} couldn't be sent. Please check the address." }
    elsif address
      { notice: "#{@user.name_or_email} #{what}. #{then_what} once they open the link in the email we sent to #{address}." }
    else
      { notice: "#{@user.name_or_email} #{what}." }
    end
  end
end
