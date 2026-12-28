module RentalPropertiesHelper
  # What a rental property's page says about it. The pages of its units say it too.
  def rental_property_texts(property)
    {
      'Property Description' => housing_text(property.description),
      'Property Highlights' => housing_list(property.property_highlights),
      'Property Features' => housing_list(property.property_features),
      'Neighbourhood Description' => housing_text(property.neighborhood_description),
      'Neighbourhood Highlights' => housing_list(property.neighborhood_highlights)
    }
  end
end
