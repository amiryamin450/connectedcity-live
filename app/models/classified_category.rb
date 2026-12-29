class ClassifiedCategory < ApplicationRecord
  extend FriendlyId
  include NameWithAddress

  has_many :classified_listings # only the ads that are switched on

  friendly_id :name, use: [:slugged, :history]

  before_destroy :stop_unless_empty, prepend: true
  # An ad that's switched off is hidden from everybody but its owner, so it doesn't stop "Destroy". It stays, and the
  # form asks for a new category.
  after_destroy { ClassifiedListing.unscoped.where(classified_category_id: id).update_all(classified_category_id: nil) }

  # Ads in each category as on the Classifieds page, for the list and for "Destroy".
  def self.ad_counts
    ClassifiedListing.group(:classified_category_id).count
  end

  private

  def stop_unless_empty
    count = self.class.ad_counts.fetch(id, 0)
    return if count.zero?

    errors.add(:base, "#{name} can't be deleted. It still has #{count} #{'ad'.pluralize(count)}. Please move or delete #{count == 1 ? 'it' : 'them'} first.")
    throw :abort
  end
end
