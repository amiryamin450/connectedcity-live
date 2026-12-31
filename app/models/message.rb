class Message < ApplicationRecord
  belongs_to :sender, class_name: "Location"

  validates :body, presence: true, length: { maximum: 10_000 } # the form allows 5,000, but a line break counts twice here

  # Written to one of these pages, and nobody there has read it yet. Without the chats whose other side was deleted
  # since: those can't be opened any more.
  scope :unread_by, ->(page_ids) {
    joins(:sender).where(has_seen: false, conversation_id: Conversation.of(page_ids).select(:id)).where.not(sender_id: page_ids)
  }

  # include ActiveModel::Validations
  # include ActiveModel::Conversion

  # extend ActiveModel::Naming

  # attr_accessor :recipients, :subject, :body, :conversation_id, :attachment

  # validates :recipients, presence: true, unless: :conversation_id
  # validates :subject, presence: true, unless: :conversation_id
  # validates :body, presence: true

  # def initialize(attributes = {})
  #   attributes.each do |name, value|
  #     send "#{name}=", value
  #   end
  # end

  # def persisted?
  #   false
  # end
end
