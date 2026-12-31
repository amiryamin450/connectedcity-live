# For tables that keep Western European letters only (latin1). Without this, an emoji ends in an error page.
class WesternLettersValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    value.to_s.encode('Windows-1252')
  rescue EncodingError
    record.errors.add(attribute, "can't have emojis or letters from other alphabets")
  end
end
