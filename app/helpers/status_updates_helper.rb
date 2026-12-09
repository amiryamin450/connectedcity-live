module StatusUpdatesHelper

  def statusable_path(statusable)
    case statusable.class.name
    when "RealEstateListing",  "NewHomeCommunity", "RentalProperty"
      [statusable.location, statusable]      
    else
      statusable
    end
  end

  # A Market Update as formatted HTML. Text written in the editor is HTML limited to the allowed tags;
  # older updates are plain text, so their line breaks are turned into paragraphs instead.
  def market_update_html(content)
    text = content.to_s
    if text.match?(/<[a-z][^>]*>/i)
      sanitize(text, tags: StatusUpdate::ALLOWED_TAGS, attributes: [])
    else
      simple_format(text)
    end
  end

  # A Market Update as plain text, e.g. for sharing.
  def market_update_text(content)
    text = content.to_s.gsub(%r{<br\s*/?>|</(p|div|li)>}i, ' ')
    CGI.unescapeHTML(strip_tags(text)).squish
  end
end
