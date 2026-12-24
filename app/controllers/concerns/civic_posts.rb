# Posts by governments get two extra fields: a category and a place (application/_civic_fields). This finds out whether
# @location is one, for the New and Edit forms and again when the server sends a form back.
module CivicPosts
  extend ActiveSupport::Concern

  private

  def load_civic_fields
    @is_municipality = @location.hall_id.present? || @location.councillor_id.present? ||
                       @location.commissioner_id.present? || @location.slug == 'city-of-vancouver'
    @vertical_market = @location.vertical_market_categories.first&.vertical_market
    category = { 164 => 'Provincial Updates', 174 => 'Federal Updates' }[@vertical_market&.id]
    @categories_news = Category.where(name: category) if category
  end
end
