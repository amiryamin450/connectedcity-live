class ClassifiedImage < ApplicationRecord

  belongs_to :classified_listing

  # The table keeps Western European letters only, so other characters in a file's name become "_".
  has_attached_file :image, :styles => { :thumb => "75x75#", :large => "320", :display => "640"},
                    :url => "/system/classified_images/:id/:style/:basename.:extension",
                    :path => ":rails_root/public/system/classified_images/:id/:style/:basename.:extension",
                    :restricted_characters => /[^\w.\-]/

  validates_attachment_presence :image
  validates_attachment_content_type :image, :content_type => ["image/jpg", "image/jpeg", "image/png", "image/gif"]
  validates_attachment_size :image, :less_than => 5.megabytes
end
