module AutomotiveListingsHelper
  CAR_FACTS = %i[
    status year make model mileage accident trim_level exterior_color interior_color enigine vehicle_type drivetrain
    transmission body stock_number
  ].freeze
  CAR_SPECS = %i[
    powertrain_specs suspension_specs specs entertainment_features seats_and_trim convenience_features body_exterior
    lighting_visibility_instruments saftey_and_security
  ].freeze

  # What is known about a car as a list, "Mileage: 12,000 km", or nil when there's nothing. What's empty is left out.
  def car_facts(car, fields)
    items = fields.filter_map do |field|
      fact = car_fact(car, field)
      tag.li(safe_join([tag.strong("#{AutomotiveListing.human_attribute_name(field)}:"), ' ', fact])) if fact.present?
    end
    tag.ul(safe_join(items), class: 'unstyled') if items.any?
  end

  def car_fact(car, field)
    case field
    when :status then car.status&.humanize
    when :mileage then "#{number_with_delimiter(car.mileage)} km" if car.mileage
    when :accident then car.accident ? ['Yes', car.accident_description.presence].compact.join(', ') : 'No'
    else car[field]
    end
  end
end
