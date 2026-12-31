class Conversation < ApplicationRecord
  has_many :messages, dependent: :destroy
  belongs_to :sender, foreign_key: :sender_id, class_name: :Location
  belongs_to :recipient, foreign_key: :recipient_id, class_name: "Location"
 
  validates :sender_id, uniqueness: { scope: :recipient_id }

  # The chats of these pages: members' profiles and businesses.
  scope :of, ->(page_ids) { where(sender_id: page_ids).or(where(recipient_id: page_ids)) }

  def self.between(one_id, other_id)
    where(sender_id: one_id, recipient_id: other_id).or(where(sender_id: other_id, recipient_id: one_id))
  end

  # The chat of these two, or a new one. Both can write their first message at the same moment: the lock makes one of
  # them wait, who then finds the chat of the other.
  def self.lookup(sender_id, recipient_id)
    between(sender_id, recipient_id).first || transaction do
      Location.where(id: [sender_id, recipient_id]).order(:id).lock.pluck(:id)
      between(sender_id, recipient_id).first || create!(sender_id: sender_id, recipient_id: recipient_id)
    end
  end

  def other_id(page_id)
    page_id == sender_id ? recipient_id : sender_id
  end

  def recipient
    Location.unscoped.where(id: recipient_id).first
  end

  def sender
    Location.unscoped.where(id: sender_id).first
  end
end
