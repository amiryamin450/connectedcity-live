class EmploymentListing < ApplicationRecord

  belongs_to :location
  belongs_to :employment_category

  validates_presence_of :title, :application_deadline, :description, :number, :employment_category_id

  has_attached_file :cover_photo, :styles => { :thumb => "75x75#", :large => "320", :display => "640"},
                    :url => "/system/employment_listing/image/:id/:style/:basename.:extension",
                    :path => ":rails_root/public/system/employment_listing/image/:id/:style/:basename.:extension"

  validates_attachment_content_type :cover_photo, :content_type => ["image/jpg", "image/jpeg", "image/png", "image/gif"]

  default_scope { where("application_deadline >= ?", Date.current) }
end
