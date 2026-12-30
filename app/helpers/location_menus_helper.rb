module LocationMenusHelper
  FOOD_AND_DINING = 2 # the channel's number

  def is_food_and_dining(location)
    location.present? && location.vertical_markets.any? { |vertical_market| vertical_market.root_id == FOOD_AND_DINING }
  end

  # What the pictures of this business are called.
  def menu_or_flyer(location)
    is_food_and_dining(location) ? 'Menu' : 'Flyer'
  end
end
