require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
# require "sprockets/railtie"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Connectbook
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.0

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    # config.autoload_lib(ignore: %w(assets tasks))
    config.autoload_paths += %W(#{config.root}/lib)

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # Set Time.zone default to the specified zone and make Active Record auto-convert to this zone.
    # Run "rake -D time" for a list of tasks for finding time zone names. Default is UTC.
    config.time_zone = 'Pacific Time (US & Canada)'

    # Enable escaping HTML in JSON.
    config.active_support.escape_html_entities_in_json = true

    # config.eager_load_paths << Rails.root.join("extras")

    # Email links use the app's own domain: CANONICAL_HOST on Heroku (connectedcity.com on live,
    # staging.connectedcity.com on staging), otherwise the settings file.
    mail_host = ENV['CANONICAL_HOST'].presence || Settings.host
    config.action_mailer.default_url_options = { :host => mail_host }
    Rails.application.routes.default_url_options[:host] = mail_host

    config.paths['app/views'] << "app/views/devise"

    # Don't generate system test files.
    config.generators.system_tests = nil

    # Don't generate RSpec tests for views and helpers
    config.generators do |g|
      g.test_framework :rspec,
        :fixtures => true,
        :view_specs => false,
        :helper_specs => false,
        :routing_specs => false,
        :controller_specs => true,
        :request_specs => true

      g.fixture_replacement :factory_girl, :dir => "spec/factories"
    end


  end
end
