class CityNewsCategory < ApplicationRecord
  extend FriendlyId
  include NameWithAddress

  has_many :city_news_articles

  friendly_id :name, use: [:slugged, :history]

  # On its page the heading is white on this colour.
  validates :heading_color, format: { with: /\A#\h{6}\z/, message: 'must be a colour' }

  before_destroy :stop_unless_empty, prepend: true

  # Articles in each category, for the list and for "Destroy".
  def self.article_counts
    CityNewsArticle.group(:city_news_category_id).count
  end

  private

  def stop_unless_empty
    count = self.class.article_counts.fetch(id, 0)
    return if count.zero?

    errors.add(:base, "#{name} can't be deleted. It still has #{count} news #{'article'.pluralize(count)}. Please move or delete #{count == 1 ? 'it' : 'them'} first.")
    throw :abort
  end
end
