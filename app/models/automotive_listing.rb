class AutomotiveListing < ApplicationRecord
  # The makes to choose from on the form. With "Other", the model says which one it is.
  MAKES = [
    'Acura', 'Alfa Romeo', 'Aston Martin', 'Audi', 'Bentley', 'BMW', 'Bugatti', 'Buick', 'Cadillac', 'Chevrolet', 'Chrysler',
    'Dodge', 'Ferrari', 'Fiat', 'Fisker', 'Ford', 'Genesis', 'GMC', 'Honda', 'Hummer', 'Hyundai', 'Infiniti', 'Jaguar',
    'Jeep', 'Kia', 'Lamborghini', 'Land Rover', 'Lexus', 'Lincoln', 'Lotus', 'Lucid', 'Maserati', 'Maybach', 'Mazda',
    'McLaren', 'Mercedes-Benz', 'MG', 'Mini', 'Mitsubishi', 'Nissan', 'Peugeot', 'Polestar', 'Pontiac', 'Porsche', 'Ram',
    'Renault', 'Rivian', 'Rolls-Royce', 'Saab', 'Scion', 'Smart', 'Subaru', 'Suzuki', 'Tesla', 'Toyota', 'VinFast',
    'Volkswagen', 'Volvo', 'Other'
  ].freeze
  SHORT_TEXTS = %i[
    title make model trim_level exterior_color interior_color enigine drivetrain transmission body stock_number
    powertrain_specs suspension_specs specs entertainment_features seats_and_trim convenience_features body_exterior
    lighting_visibility_instruments saftey_and_security
  ].freeze

  belongs_to :location

  enum status: [:new, :used], _prefix: :true

  searchable do
    text :title, boost: 5
    text :make, boost: 3
    text :model, boost: 3
    text :vehicle_type
    text :trim_level
    text :description

    text :city do
      location.city.name if location && location.city
    end

    [:municipality_id, :district_id, :city_id, :neighborhood_id, :sub_neighborhood_id].each { |a|
      integer a do
        location.send(a).presence
      end
    }
  end

  monetize :price_cents, numericality: { greater_than_or_equal_to: 0, less_than: 10_000_000 }

  has_many :sub_images, class_name: "AutomotiveListingImage", dependent: :destroy
  accepts_nested_attributes_for :sub_images, allow_destroy: true

  before_validation { self.accident_description = nil unless accident }

  validates :title, :status, :price, :year, :make, :model, :trim_level, :mileage, presence: true
  validates :year, inclusion: { in: ->(_) { years } }, allow_nil: true
  validates :mileage, numericality: { only_integer: true, in: 0..9_999_999 }, allow_nil: true
  validates(*SHORT_TEXTS, length: { maximum: 100 })
  validates :vehicle_type, length: { maximum: 150 }
  validates :accident_description, length: { maximum: 255 }
  validates :description, length: { maximum: 65_535 }
  validates(*SHORT_TEXTS, :vehicle_type, :accident_description, :description, western_letters: true)

  has_attached_file :main_image, styles: {thumb: "75x75#", list: "320", display: "750", :hp_list => "168x95" }, url: "/system/automotive_listing/main_image/:id/:style/:basename.:extension", path: ":rails_root/public/system/automotive_listing/main_image/:id/:style/:basename.:extension", default_url: "/default_images/automotive_listing/main_image/:style/missing.jpg"

  validates_attachment_content_type :main_image, content_type: %w[image/jpeg image/png image/gif], message: 'must be a picture (JPG, PNG or GIF)'
  validates_attachment_size :main_image, less_than: 5.megabytes

  scope :available_in, ->(municipality_id = nil, city_id = nil, district_id = nil, neighborhood_id = nil, sub_neighborhood_id = nil) {
    if municipality_id.present?
      locations = Location.where(municipality_id: municipality_id)
    else
      locations = Location.where(city_id: city_id)
    end
    locations = locations.where(district_id: district_id) if district_id.present?
    locations = locations.where(neighborhood_id: neighborhood_id) if neighborhood_id.present?
    locations = locations.where(sub_neighborhood_id: sub_neighborhood_id) if sub_neighborhood_id.present?
    req = where("location_id IN (?)", locations.select(:id))
  }

  scope :make_by, ->(make) {
    where(make: make)
  }

  # The model years to choose from: next year's cars are sold this year.
  def self.years = (1990..Date.current.year + 1)

  # The main image and the others, for the car's page. A car can be without any.
  def photos
    [main_image, *sub_images.map(&:image)].select(&:present?)
  end

  # The photos chosen under "More photos" on the form, besides the ones the car has.
  def new_images=(files)
    files.compact_blank.each { |file| sub_images.build(image: file) }
  end

  def self.ransackable_attributes(auth_object = nil)
    ["accident", "body", "body_exterior", "convenience_features", "created_at", "description", "drivetrain", "enigine", "entertainment_features", "exterior_color", "id", "interior_color", "lighting_visibility_instruments", "local", "location_id", "main_image_content_type", "main_image_file_name", "main_image_file_size", "main_image_updated_at", "make", "mileage", "model", "powertrain_specs", "price_cents", "saftey_and_security", "seats_and_trim", "specs", "status", "stock_number", "suspension_specs", "title", "transmission", "trim_level", "updated_at", "vehicle_type", "year"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["location"]
  end
end
