require "active_support/core_ext/integer/time"

Connectbook::Application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # In the development environment your application's code is reloaded any time
  # it changes. This slows down response time but is perfect for development
  # since you don't have to restart the web server when you make code changes.
  config.enable_reloading = true

  # Do not eager load code on boot.
  config.eager_load = false

  # Show full error reports.
  config.consider_all_requests_local = true

  # Enable server timing
  config.server_timing = true

  # Enable/disable caching. By default caching is disabled.
  # Run rails dev:cache to toggle caching.
  if Rails.root.join("tmp/caching-dev.txt").exist?
    config.action_controller.perform_caching = true
    config.action_controller.enable_fragment_cache_logging = true

    config.cache_store = :memory_store
    config.public_file_server.headers = {
      "Cache-Control" => "public, max-age=#{2.days.to_i}"
    }
  else
    config.action_controller.perform_caching = false

    config.cache_store = :null_store
  end

  # Log to STDOUT by default
  config.logger = ActiveSupport::Logger.new(STDOUT)
  .tap  { |logger| logger.formatter = ::Logger::Formatter.new }
  .then { |logger| ActiveSupport::TaggedLogging.new(logger) }

  # config.log_level = :debug
  # config.logger = Logger.new(STDOUT)
  # config.logger.level = Logger::DEBUG

  config.action_mailer.raise_delivery_errors = true

  config.action_mailer.perform_caching = false

  # Emails open in a browser tab (letter_opener) instead of being sent: a local database is usually a copy of live,
  # with real people's addresses. Links in them point to localhost:3000 (config/settings/development.yml).
  config.action_mailer.delivery_method = :letter_opener
  config.action_mailer.perform_deliveries = true

  # Print deprecation notices to the Rails logger.
  config.active_support.deprecation = :log

  # Raise exceptions for disallowed deprecations.
  config.active_support.disallowed_deprecation = :raise

  # Tell Active Support which deprecation messages to disallow.
  config.active_support.disallowed_deprecation_warnings = []

  # Raise an error on page load if there are pending migrations.
  config.active_record.migration_error = :page_load

  # Highlight code that triggered database queries in logs.
  config.active_record.verbose_query_logs = true

  # Highlight code that enqueued background job in logs.
  config.active_job.verbose_enqueue_logs = true

  config.assets.js_compressor = Uglifier.new(harmony: true)
  config.assets.css_compressor = :sass

  # Debug mode disables concatenation and preprocessing of assets.
  # This option may cause significant delays in view rendering with a large
  # number of complex assets.
  config.assets.debug = true

  # Suppress logger output for asset requests.
  config.assets.quiet = true

  # Raises error for missing translations.
  # config.i18n.raise_on_missing_translations = true

  # Annotate rendered view with file names.
  # config.action_view.annotate_rendered_view_with_filenames = true

  # Raise error when a before_action's only/except options reference missing actions
  # config.action_controller.raise_on_missing_callback_actions = true

  # Use an evented file watcher to asynchronously detect changes in source code,
  # routes, locales, etc. This feature depends on the listen gem.
  config.file_watcher = ActiveSupport::EventedFileUpdateChecker

  config.to_prepare do
    Devise::SessionsController.layout "application_v_2"
  end

  Paperclip.options[:command_path] = '/usr/local/bin/'

  # S3_ENDPOINT is set when the bucket is on S3-compatible storage outside AWS (FullHost),
  # which only serves path-style addresses (see FileStorage).
  # On a local copy, photos already in the database show from the bucket in .env.development, and new uploads are
  # saved on this computer instead (config/initializers/local_uploads.rb).
  s3_endpoint = ENV['S3_ENDPOINT'].presence
  config.paperclip_defaults = {
    storage: :s3,
    url: s3_endpoint ? ":s3_path_url" : ":s3_domain_url",
    path: "/system/:class/:id.:style.:extension",
    s3_host_name: s3_endpoint ? URI(s3_endpoint).host : "s3.#{ENV['AWS_REGION']}.amazonaws.com",
    s3_options: s3_endpoint ? { endpoint: s3_endpoint, force_path_style: true } : {},
    s3_protocol: "https",
    s3_credentials: {
      bucket: ENV['S3_BUCKET_NAME'],
      access_key_id: ENV['AWS_ACCESS_KEY_ID'],
      secret_access_key: ENV['AWS_SECRET_ACCESS_KEY'],
      s3_region: ENV['AWS_REGION'],
    }
  }
end
