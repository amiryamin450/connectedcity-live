class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  # The picture for an area without its own home page image. Production serves images only under their
  # fingerprinted names, so a fixed "/assets/..." address 404s; the asset pipeline gives the right one.
  DEFAULT_HOME_PAGE_IMAGE = ->(_attachment) { ActionController::Base.helpers.asset_path('home_page_image/default.jpg') }
end
