class RealEstateListingImage < ApplicationRecord
  belongs_to :real_estate_listing

  has_attached_file :image, :styles => { :thumb => "75x75#", :large => "320x240#", :display => "360x270#"},
                    :url => "/system/real_estate_listing_image/:id/:style/:basename.:extension",
                    :path => ":rails_root/public/system/real_estate_listing_image/:id/:style/:basename.:extension"

  validates_attachment_presence :image
  validates_attachment_content_type :image, content_type: %w[image/jpeg image/png image/gif image/webp image/bmp], message: 'must be a picture (JPG, PNG, GIF or WebP)'
  validates_attachment_size :image, :less_than => 5.megabytes
end
