# Text written in the site's rich text editor (Market Updates, News and Blogs). Only basic formatting is kept,
# and the limit counts the text a reader sees, not the HTML around it. Each model sets MAX_VISIBLE_CHARACTERS.
module RichTextContent
  extend ActiveSupport::Concern

  ALLOWED_TAGS = %w[b strong i em u p div br ul ol li].freeze
  ALLOWED_ATTRIBUTES = [].freeze
  # The content column is TEXT, which holds 65,535 bytes including the formatting.
  MAX_BYTES = 65_535

  included do
    before_validation :clean_content, if: :will_save_change_to_content?
    validate :content_within_limits
  end

  # The text a reader sees, without formatting.
  def visible_content
    CGI.unescapeHTML(ActionController::Base.helpers.strip_tags(content.to_s))
  end

  private

  def clean_content
    self.content = ActionController::Base.helpers.sanitize(content.to_s, tags: self.class::ALLOWED_TAGS, attributes: self.class::ALLOWED_ATTRIBUTES).strip
  end

  def content_within_limits
    text = visible_content
    maximum = self.class::MAX_VISIBLE_CHARACTERS
    if text.gsub(/[[:space:]​﻿]/, '').empty?
      errors.add(:content, :blank)
    elsif text.length > maximum
      errors.add(:content, "is too long (#{text.length} characters, the maximum is #{maximum})")
    elsif content.to_s.bytesize > MAX_BYTES
      errors.add(:content, "is too long with its formatting, please shorten it")
    end
  end
end
