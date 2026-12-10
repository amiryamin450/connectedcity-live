# Showing text from the rich text editor (Market Updates, News and Blogs).
module RichTextHelper
  # As formatted HTML. Text written in the editor is HTML limited to the allowed tags; older text is plain, so
  # its line breaks are turned into paragraphs instead.
  def rich_text_html(content)
    text = content.to_s
    if rich_text?(text)
      sanitize(text, tags: RichTextContent::ALLOWED_TAGS, attributes: [])
    else
      simple_format(text)
    end
  end

  # As plain text, e.g. for previews and sharing.
  def rich_text_plain(content)
    text = content.to_s.gsub(%r{<br\s*/?>|</(p|div|li)>}i, ' ')
    CGI.unescapeHTML(strip_tags(text)).squish
  end

  # What the editor starts with. Older plain text gets paragraphs, so its line breaks show; a new post starts
  # empty (not "<p></p>", which the text box would show as it is if the editor didn't start).
  def rich_text_for_editor(content)
    text = content.to_s
    text.blank? || rich_text?(text) ? text : String.new(simple_format(text))
  end

  private

  def rich_text?(text)
    text.match?(/<[a-z][^>]*>/i)
  end
end
