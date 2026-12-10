# Whole pages for visitors who aren't signed in, kept for 10 minutes (caching phase 2): home, the pages with post
# cards and business pages. Signed-in users always get a fresh page, and so do requests with a query string or a
# flash message. Security tokens differ for every visitor: while a page is rendered for storing, its tokens are
# placeholders that remember which form they belong to, and every visitor gets their own tokens filled in.
module PageCaching
  extend ActiveSupport::Concern

  # In memory and capped, so crawlers going through thousands of pages can't fill the dyno's disk; the least used
  # pages are dropped first. Pages are stored compressed, at about a tenth of their size.
  STORE = ActiveSupport::Cache::MemoryStore.new(size: 32.megabytes)
  EXPIRES_IN = 10.minutes
  TOKEN_PLACEHOLDER = /__CC_CSRF_(g|\h+)__/

  class_methods do
    # Declare it after the controller's other callbacks, so access checks and redirects still run on every visit.
    def caches_page_for_visitors(*actions)
      around_action :serve_page_for_visitors, only: actions
    end
  end

  private

  def serve_page_for_visitors
    return yield unless page_for_visitors?

    # set_up turns the sidebar and location cookies into these, and the pages show them.
    key = ['page/v1', request.base_url, request.path, @sidebar_class, @base_path, @district&.id]
    if (stored = STORE.read(key))
      return render html: with_visitor_tokens(Zlib::Inflate.inflate(stored).force_encoding(Encoding::UTF_8)).html_safe
    end

    @storing_page = true
    yield
    @storing_page = false
    html = response.body
    if response.status == 200 && response.media_type == 'text/html' && flash.empty?
      STORE.write(key, Zlib::Deflate.deflate(html), expires_in: EXPIRES_IN)
    end
    response.body = with_visitor_tokens(html) if html.match?(TOKEN_PLACEHOLDER)
  end

  def page_for_visitors?
    perform_caching && (request.get? || request.head?) && request.query_string.blank? && !request.xhr? &&
      (request.format.html? || request.format == Mime::ALL) && !user_signed_in? && flash.empty?
  end

  # Rails' own method, used by csrf_meta_tags and every form.
  def form_authenticity_token(form_options: {})
    return super unless @storing_page

    action, method = form_options.values_at(:action, :method)
    "__CC_CSRF_#{action && method ? JSON.generate([action.to_s, method.to_s]).unpack1('H*') : 'g'}__"
  end

  def with_visitor_tokens(html)
    html.gsub(TOKEN_PLACEHOLDER) do
      form = Regexp.last_match(1)
      next form_authenticity_token if form == 'g'

      action, method = JSON.parse([form].pack('H*').force_encoding(Encoding::UTF_8))
      form_authenticity_token(form_options: { action: action, method: method })
    end
  end
end
