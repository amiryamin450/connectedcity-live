class MediaAttachment < ApplicationRecord
  # A YouTube video's address, however it was copied: from the browser, the Share button, a playlist, a Short or a live
  # video. The group is the video's id.
  YOUTUBE_LINK = %r{\A\s*https?://(?:(?:www|m|music)\.)?(?:youtu\.be/|youtube\.com/(?:shorts/|live/|embed/|watch\?(?:\S*&)?v=))([\w-]{11})}

  before_save :set_fields, :unless => :stream_video?

  belongs_to :attachable, polymorphic: true
  belongs_to :location, foreign_key: "attachable_id"
  belongs_to :category, optional: true
  has_many :videos, dependent: :destroy

  validates_presence_of :attachment, :title, :unless => :stream_video?
  validates_format_of :attachment, with: YOUTUBE_LINK, allow_blank: true, unless: :stream_video?,
                                   message: "isn't one we recognise. Please copy it from the video's Share button."

  default_scope { where(is_draft: false) }

  def self.ransackable_attributes(auth_object = nil)
    ["attachable_id", "attachable_type", "attachment", "attachment_html", "category_id", "created_at", "description", "id", "is_draft", "is_stream_video", "latitude", "longitude", "media_source", "media_source_id", "thumb_url", "title", "updated_at"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["category", "location", "videos"]
  end

  def thumbnail_url style=:original
    if self.is_stream_video
      self.videos.first&.thumbnail&.file? ? self.videos.first.thumbnail.url(style) : "home_page_image/default.jpg"
    else
      self.thumb_url
    end
  end

  def stream_video?
    self.is_stream_video
  end

  def geo_location
    if latitude.blank? || longitude.blank?
      {:lat => self.location.latitude, :long => self.location.longitude}
    else
      {:lat => latitude, :long => longitude}
    end
  end

  def youtube_source?
    media_source.downcase == "youtube"
  end

  protected

  def set_fields
    youtube_id = attachment[YOUTUBE_LINK, 1]
    self.thumb_url = "https://img.youtube.com/vi/#{youtube_id}/0.jpg"
    self.media_source = 'youtube'
    self.media_source_id = youtube_id
    self.attachment_html = "<iframe width='853' height='480' src='http://www.youtube.com/embed/#{youtube_id}' frameborder='0' allowfullscreen></iframe>"
  end
end
