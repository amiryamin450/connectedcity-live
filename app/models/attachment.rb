# A post's extra photo (see HasPhotos). The attachments table dates from 2012, made for photos on any kind of
# record, and stayed unused until posts could have more than one photo.
class Attachment < ApplicationRecord
  CONTENT_TYPES = %w[image/jpg image/jpeg image/png image/gif].freeze
  MAX_SIZE = 5.megabytes

  belongs_to :attachable, polymorphic: true

  # thumb: the Edit forms; large: the sliders in pop-ups and on full posts. File names keep only letters, digits,
  # dots and dashes: the table's utf8 columns can't store emoji.
  has_attached_file :image, styles: { thumb: "150x150#", large: "1200x1200>" },
                    url: "/system/attachments/:id/:style/:basename.:extension",
                    path: ":rails_root/public/system/attachments/:id/:style/:basename.:extension",
                    restricted_characters: /[^\w.\-]/

  validates_attachment_presence :image
  validates_attachment_size :image, less_than: MAX_SIZE
  validates_attachment_content_type :image, content_type: CONTENT_TYPES
end
