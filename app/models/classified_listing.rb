class ClassifiedListing < ApplicationRecord
  MAX_PHOTOS = 5

  belongs_to :user, optional: true # the members behind most old ads are gone
  belongs_to :classified_category
  belongs_to :province
  belongs_to :city
  belongs_to :neighborhood, optional: true # the form doesn't ask for one
  # The city's name for lists: older ads are in cities that are switched off, and a city's map outline is big.
  belongs_to :place, -> { unscope(where: :is_active).select(:id, :csdname) }, class_name: 'City', foreign_key: :city_id, optional: true

  has_many :classified_images, dependent: :destroy, validate: false # checked in photos_allowed

  default_scope { where(active: true) }

  # Ads with every one of these words. The table can't compare its texts with an emoji, so they're converted first.
  scope :with_words, ->(words) do
    words.to_s.split.first(10).reduce(all) do |ads, word|
      ads.where('CONVERT(classified_listings.title USING utf8mb4) LIKE :word OR CONVERT(classified_listings.description USING utf8mb4) LIKE :word', word: "%#{sanitize_sql_like(word)}%")
    end
  end

  validates_presence_of :condition, :description, :price, :title, :classified_category_id, :address, :city_id, :province_id, :postal_code
  validates_length_of :title, maximum: 100
  validates_length_of :address, :address_1, :postal_code, maximum: 255
  validates_length_of :description, maximum: 5000
  validate :photos_allowed, :letters_allowed

  accepts_nested_attributes_for :classified_images, allow_destroy: true

  monetize :price_cents, numericality: { greater_than_or_equal_to: 0, less_than: 10_000_000 }

  # The photos chosen in the form, besides the ones the ad has.
  def new_images=(files)
    files.compact_blank.each { |file| classified_images.build(image: file) }
  end

  private

  def photos_allowed
    added = classified_images.select(&:new_record?)
    count = classified_images.reject(&:marked_for_destruction?).size
    errors.add(:photos, "can't be more than #{MAX_PHOTOS} (this would make #{count})") if added.any? && count > MAX_PHOTOS
    added.reject(&:valid?).each do |photo|
      errors.add(:photos, "must be JPG, PNG or GIF files of up to 5 MB (#{photo.image_file_name.presence || 'unnamed file'})")
    end
  end

  # The table keeps Western European letters only. Without this an emoji ends in an error page.
  def letters_allowed
    %i[title description address address_1 postal_code].each do |field|
      self[field].to_s.encode('Windows-1252')
    rescue EncodingError
      errors.add(field, "can't have emojis or letters from other alphabets")
    end
  end
end
