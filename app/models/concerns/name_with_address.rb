# A name that the page address is made from, for the admin forms: what's wrong shows at the field instead of ending in
# an error page.
module NameWithAddress
  extend ActiveSupport::Concern

  included do
    validates :name, presence: true, length: { maximum: 100 }
    validates :description, length: { maximum: 5000 }, if: -> { has_attribute?(:description) }
    validate :letters_allowed
    validate :name_is_free, if: :name_changed?
  end

  private

  # The tables can't keep emojis, and the oldest ones only Western European letters.
  def letters_allowed
    attributes.slice('name', 'description').each do |field, text|
      if self.class.columns_hash[field].collation.to_s.start_with?('latin1')
        text.to_s.encode('Windows-1252')
      elsif text.to_s.match?(/[^\u0000-\uFFFF]/)
        errors.add(field, "can't have emojis")
      end
    rescue EncodingError
      errors.add(field, "can't have emojis or letters from other alphabets")
    end
  end

  # friendly_id keeps its own list of addresses, and the oldest records aren't in it. A second one with such a name got
  # the address of the first, and its "Edit" opened the first.
  def name_is_free
    return if errors.include?(:name) # the database can't even search for an emoji

    others = self.class.where.not(id: id)
    other = others.find_by(name: name) || others.find_by(slug: name.to_s.parameterize)
    errors.add(:name, "is already used: #{other.name} (#{other.slug})") if other
  end
end
