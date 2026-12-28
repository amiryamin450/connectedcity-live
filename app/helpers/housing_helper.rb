# For the pages and forms of real estate listings, rental properties and units, new home communities and new homes.
module HousingHelper
  # On one line, without the parts a record doesn't have: "1033 Haro Street · Vancouver, V6E 1C8".
  def housing_address(record, street, suite = nil)
    city = [record.city&.name, record.province&.abbr].compact_blank.join(' ')
    [street, suite, [city, record.postal_code].compact_blank.join(', ')].compact_blank.join(' · ')
  end

  # A description as HTML, or nil when a reader wouldn't see any text.
  def housing_text(text)
    description_html(text) if rich_text_plain(text).present?
  end

  # The boxes with "one item per line" as a list. Some have a dash before every item, or nothing but "---".
  def housing_list(text)
    items = text.to_s.lines.map { |line| line.sub(/\A[\s-]+/, '').strip }.reject { |item| item.blank? || item == '[]' }
    tag.ul(safe_join(items.map { |item| tag.li(item) })) if items.any?
  end

  # "$250.00 / Monthly"
  def association_fee(record)
    return unless record.association_fee

    [number_to_currency(record.association_fee), record.association_fee_period.presence].compact.join(' / ')
  end

  # A link to another site, when what was typed in is one.
  def outside_link(name, url)
    link_to(name, url, target: :_blank, rel: :noopener) if url.to_s.match?(%r{\Ahttps?://}i)
  end

  def web_address_input(form, field, label:, hint: nil)
    form.input field, as: :url, label: label, hint: hint, input_html: { data: { msg_url: 'Please enter the full address, starting with http:// or https://' } }
  end

  # A box on a form with its unit in front of it or behind it.
  def input_with_unit(form, field, before: nil, after: nil, **options)
    unit = ->(text) { tag.span(text, class: 'input-group-text') if text }
    form.input field do
      tag.div(safe_join([unit[before], form.input_field(field, class: 'form-control', **options), unit[after]]), class: 'input-group')
    end
  end

  # Prices and fees of housing are whole dollars: the tables keep no cents.
  def dollars_input(form, field)
    input_with_unit form, field, before: '$', as: :integer, step: 1, data: {
      rule_range: [0, 9_999_999_999], msg_range: 'Please enter an amount up to $9,999,999,999.', msg_step: 'Please enter whole dollars, without cents.'
    }
  end

  def square_feet_input(form, field)
    input_with_unit form, field, after: 'sq ft', as: :integer, step: 1, data: {
      rule_range: [0, 9_999_999], msg_range: 'Please enter a size up to 9,999,999.', msg_step: 'Please enter a whole number.'
    }
  end

  def year_input(form, field)
    last_year = Date.current.year + 10
    form.input field, as: :integer, input_html: { step: 1, data: { rule_range: [1800, last_year], msg_range: "Please enter a year from 1800 to #{last_year}.", msg_step: 'Please enter a whole number.' } }
  end

  # The latest date keeps browsers from accepting a year of six digits.
  def date_input(form, field)
    form.input field, as: :string, input_html: { type: 'date', max: '9999-12-31', value: form.object.public_send(field)&.to_date }
  end
end
