class RentalProperty < ApplicationRecord
  extend FriendlyId

  belongs_to :city
  belongs_to :province
  belongs_to :location
  belongs_to :neighborhood, optional: true
  belongs_to :district, optional: true

  # For lists: everything except the rentals of private profiles.
  scope :not_private, -> { joins(:location).merge(Location.not_private) }

  has_many :rental_units
  has_many :status_updates, as: :statusable, dependent: :destroy

  friendly_id :name, use: [:slugged, :history]

  has_attached_file :cover_photo, :styles => { :thumb => "100x178", :list => "168x80", :bia_display => "250x100" },
  :url => "/system/rental_properties/cover_photo/:id/:style/:basename.:extension",
  :path => ":rails_root/public/system/rental_properties/cover_photo/:id/:style/:basename.:extension"


  validates_attachment_content_type :cover_photo, content_type: %w[image/jpeg image/png image/gif image/webp image/bmp], message: 'must be a picture (JPG, PNG, GIF or WebP)'
  validates_presence_of :name, :address_1, :city_id, :province_id, :postal_code

  geocoded_by :full_street_address
  after_validation :geocode
  accepts_nested_attributes_for :status_updates, allow_destroy: true

  STYLES = %w(Apartments Condominiums Houses Townhomes)

  def logo
    self.cover_photo
  end

  def vertical_markets
    VerticalMarket.where(id: 17)
  end

  def vertical_market_categories
    nil
  end

  def full_street_address
    if city and province
      [address_1, city.name, province&.abbr, 'CA', postal_code].compact.join(', ')
    else
      ''
    end
  end


  def geo_location
    {:lat => latitude, :long => longitude}
  end

  before_save do
    self.neighborhood = Neighborhood.calculate(self.longitude, self.latitude) if self.geocoded?
    self.district = self.neighborhood.district if self.neighborhood.present? and self.neighborhood.district.present?
  end

  searchable do
    text :name, boost: 5
    text :address_1, boost: 3
    text :description
  end
end
