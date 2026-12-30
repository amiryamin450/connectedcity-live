class LocationMenu < ApplicationRecord
  belongs_to :location

  has_attached_file :image, :styles => { :thumb => "75x75#", :large => "320x240#", :display => "360x270#"},
                    :url => "/system/location_menu/:id/:style/:basename.:extension",
                    :path => ":rails_root/public/system/location_menu/:id/:style/:basename.:extension"

  validates_attachment_presence :image
  validates_attachment_content_type :image, :content_type => ["image/jpg", "image/jpeg", "image/png", "image/gif"], :message => 'must be a JPG, PNG or GIF picture'

  validates_attachment_size :image, :less_than => 5.megabytes

  include Rails.application.routes.url_helpers

  def to_jq_upload
    {
      "name" => read_attribute(:image_file_name),
      "size" => read_attribute(:image_file_size),
      "url" => image.url(:original),
      "thumbnail_url" => image.url(:thumb),
      "delete_url" => location_image_path(self),
      "delete_type" => "DELETE" 
    }
  end
end
