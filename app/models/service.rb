class Service < ApplicationRecord
  belongs_to :location

  extend FriendlyId
  friendly_id :name, use: [:slugged, :history]

  validates_presence_of :description, :name
  has_attached_file :image, styles: { thumb: "150x150#", list: "320x200#" },
                    :url => "/system/service/images/:id/:style/:basename.:extension",
                    :path => ":rails_root/public/system/service/images/:id/:style/:basename.:extension"

  validates_attachment_content_type :image, :content_type => ["image/jpg", "image/jpeg", "image/png", "image/gif"]
  include HasPhotos

  after_save do |service|
    Sunspot.index! service.location if service.location
  end

  def self.ransackable_attributes(auth_object = nil)
    ["name", "description"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["location"]
  end
end
