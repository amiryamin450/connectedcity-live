module ClassifiedListingsHelper
  def classified_condition(listing)
    CLASSIFIED_CONDITION_OPTIONS.key(listing.condition)
  end
end
