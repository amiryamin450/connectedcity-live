module CityNewsArticlesHelper
  # For the form: [["Vancouver Downtown", [["West End", 21447], ...]], ...]. Only names and numbers, because the outline of
  # a neighbourhood is large.
  def neighborhoods_by_district(districts)
    rows = Neighborhood.where(district_id: districts.map(&:id)).pluck(:district_id, :neighborhd, :nid).group_by(&:first)
    districts.map { |district| [district.name, rows.fetch(district.id, []).map { |_, name, nid| [name, nid] }] }
  end
end
