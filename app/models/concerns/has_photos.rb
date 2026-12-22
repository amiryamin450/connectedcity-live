# Extra photos on a post, up to MAX_EXTRA_PHOTOS besides the post's own photo: Market Updates, News, Events,
# Services, Products, Blogs and Coupons (not Videos). The forms send the chosen files in new_photos and the photos
# ticked "Remove" in remove_photo_ids; they're saved, or rejected, together with the post.
module HasPhotos
  extend ActiveSupport::Concern

  MAX_EXTRA_PHOTOS = 4

  included do
    # Checked in photos_allowed, with messages for the form instead of Rails' "Photos is invalid".
    has_many :photos, -> { order(:id) }, as: :attachable, class_name: 'Attachment', inverse_of: :attachable,
                      dependent: :destroy, autosave: true, validate: false
    before_validation :build_new_photos
    validate :photos_allowed
  end

  # The files become photos when the post is validated: Paperclip resizes a photo as soon as it's assigned, and
  # on create CanCanCan builds a post from the form that the action then builds again, so only the post that's
  # saved does that work.
  def new_photos=(files)
    @new_photo_files = Array(files).select(&:present?)
  end

  def remove_photo_ids=(ids)
    ids = Array(ids).reject(&:blank?).map(&:to_i)
    photos.each { |photo| photo.mark_for_destruction if ids.include?(photo.id) }
  end

  # The photos the post has once this save is done.
  def kept_photos
    photos.reject(&:marked_for_destruction?)
  end

  private

  def build_new_photos
    Array(@new_photo_files).each { |file| photos.build(image: file) }
    @new_photo_files = nil
  end

  def photos_allowed
    count = kept_photos.size
    errors.add(:photos, "can't be more than #{MAX_EXTRA_PHOTOS} besides the main photo (this would make #{count})") if count > MAX_EXTRA_PHOTOS
    photos.select(&:new_record?).reject(&:valid?).each do |photo|
      errors.add(:photos, "must be JPG, PNG or GIF files of up to 5 MB (#{photo.image_file_name.presence || 'unnamed file'})")
    end
  end
end
