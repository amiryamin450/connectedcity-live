class EmploymentCategory < ApplicationRecord
  extend FriendlyId
  include NameWithAddress

  has_many :employment_listings # only the jobs whose deadline isn't over

  friendly_id :name, use: [:slugged, :history]

  before_destroy :stop_unless_empty, prepend: true
  # An old job is hidden from everybody but the managers of its business, so it doesn't stop "Destroy". It stays, and
  # the form asks for a new category.
  after_destroy { EmploymentListing.unscoped.where(employment_category_id: id).update_all(employment_category_id: nil) }

  # Jobs in each category as on the Jobs page (not the ones whose business is gone), for the list and for "Destroy".
  def self.open_job_counts
    EmploymentListing.joins(:location).group(:employment_category_id).count
  end

  private

  def stop_unless_empty
    count = self.class.open_job_counts.fetch(id, 0)
    return if count.zero?

    errors.add(:base, "#{name} can't be deleted. It still has #{count} open #{'job'.pluralize(count)}. Please move or delete #{count == 1 ? 'it' : 'them'} first.")
    throw :abort
  end
end
