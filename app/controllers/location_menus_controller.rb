# The menus of restaurants and the flyers of all other businesses: one picture each.
class LocationMenusController < ApplicationController
  layout 'application_v_2'

  before_action :find_location
  load_and_authorize_resource :location_menu, through: :location

  def index
    @location_menus = @location.location_menus
  end

  def show
  end

  def new
  end

  # load_and_authorize_resource has given the new one its picture. Doing it again would resize it twice.
  def create
    if @location_menu.save
      redirect_to location_location_menus_path(@location), notice: "#{menu_or_flyer} was successfully created."
    else
      render action: 'new'
    end
  end

  def edit
  end

  def update
    if @location_menu.update(location_menu_params)
      redirect_to location_location_menus_path(@location), notice: "#{menu_or_flyer} was successfully updated."
    else
      render action: 'edit'
    end
  end

  def destroy
    @location_menu.destroy
    redirect_to location_location_menus_path(@location), notice: "#{menu_or_flyer} was deleted."
  end

  private

  # A browser sends nothing for a file box without a file, so this can be empty.
  def location_menu_params
    params.permit(location_menu: [:image]).fetch(:location_menu, {})
  end

  def find_location
    @location = Location.friendly.find(params[:location_id])
  end

  def menu_or_flyer
    helpers.menu_or_flyer(@location)
  end
end
