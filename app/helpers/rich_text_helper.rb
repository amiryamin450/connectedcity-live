# Showing the texts of posts: from the rich text editor (Market Updates, News and Blogs) and plain descriptions.
module RichTextHelper
  # An emoji: a flag (two regional letters) or an emoji character, with its skin tone and joined parts.
  EMOJI = /\p{Regional_Indicator}{2}|(?:\p{Emoji_Presentation}|\p{Extended_Pictographic}\u{FE0F})[\u{1F3FB}-\u{1F3FF}]?(?:\u{200D}(?:\p{Emoji_Presentation}|\p{Extended_Pictographic}\u{FE0F}?)[\u{1F3FB}-\u{1F3FF}]?)*/

  # As formatted HTML. Text written in the editor is HTML limited to the allowed tags; older text is plain, so
  # its line breaks are turned into paragraphs instead. Emojis are wrapped so they show a little larger: the HTML
  # has no attributes at this point, so they can only be in the text.
  def rich_text_html(content)
    text = content.to_s
    html = rich_text?(text) ? sanitize(text, tags: RichTextContent::ALLOWED_TAGS, attributes: []) : simple_format(text)
    html.gsub(EMOJI) { |emoji| %(<span class="rich-text-emoji">#{emoji}</span>) }.html_safe
  end

  # As one run of formatted text for short previews (the business page's Market Updates, News and Blogs): bold,
  # italic, underline and emojis stay; paragraphs, line breaks and list items become spaces, as in
  # rich_text_plain, so it can sit inside a <p>. The only spans and classes are the emoji wrappers added above.
  def rich_text_preview(content)
    html = rich_text_html(content).to_str.gsub(%r{<br\s*/?>|</?(p|div|ul|ol|li)>}i, ' ').squish
    sanitize(html, tags: %w[b strong i em u span], attributes: %w[class])
  end

  # A description typed in a plain text box (products, services, events, deals and jobs), with its line breaks. Some old
  # job posts are HTML: their links, pictures and headings stay, but nothing that can run as a script. Options: other
  # tags and attributes than usual, as for sanitize.
  def description_html(text, **options)
    rich_text?(text.to_s) ? sanitize(text, options) : simple_format(text)
  end

  # As plain text, e.g. for previews and sharing.
  def rich_text_plain(content)
    text = content.to_s.gsub(%r{<br\s*/?>|</(p|div|li|h[1-6])>}i, ' ')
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
