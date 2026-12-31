class MessagesController < ApplicationController
  layout 'application_v_2'

  # An open chat asks for new messages every few seconds, so these two load nothing else.
  skip_before_action :set_up, only: [:send_message, :reload_messages]
  before_action :authenticate_user! # also when a page was open for so long that its form has expired
  before_action :set_chat, only: [:send_message, :reload_messages]

  # business: the one you manage that a member wrote to. In your own chats it's nil.
  Chat = Struct.new(:partner, :business, :last_message, :unread)

  # index, show and destroy are the old inbox, which was used until 2016.
  def index
    @folder = params[:folder] || "inbox"

    mailboxes = [current_user, *businesses_and_areas].map(&:mailbox)
    @conversations = case @folder
                     when "inbox" then mailboxes.flat_map { |mailbox| mailbox.inbox.to_a }
                     when "sent" then mailboxes.flat_map { |mailbox| mailbox.sentbox.to_a }
                     when "trash" then mailboxes.flat_map { |mailbox| mailbox.trash.to_a }
                     end
    @conversations = @conversations.sort_by(&:updated_at).reverse unless @conversations.nil?

    add_breadcrumb "Messaging"
    add_breadcrumb t("messaging.#{@folder}"), url_for(folder: params[:folder])
  end

  def show
    @conversation = Mailboxer::Conversation.find_by_id params[:id]

    current_manager = current_user
    if !@conversation.is_participant? current_manager
      current_manager = manager @conversation, businesses_and_areas
    end

    unless @conversation.is_participant? current_manager
      flash[:alert] = "You do not have permission to view that conversation."
      return redirect_to action: :index
    end

    current_manager.mark_as_read @conversation

    add_breadcrumb "Messaging"
    add_breadcrumb @conversation.subject, url_for(@conversation)
  end

  def destroy
    conversation = Mailboxer::Conversation.find_by_id params[:id]

    if conversation.is_participant? current_user
      if conversation.is_trashed? current_user
        current_user.mark_as_deleted conversation
      else
        current_user.trash conversation
      end
    end

    current_manager = manager conversation, businesses_and_areas
    if current_manager
      if conversation.is_trashed? current_manager
        current_manager.mark_as_deleted conversation
      else
        current_manager.trash conversation
      end
    end

    redirect_back fallback_location: messages_path
  end

  # "Messaging": your chats with members and businesses, and what members wrote to the businesses you manage.
  def messenger
    if params[:recipient].present?
      set_chat
      return redirect_to messenger_path if @conversation.nil? && my_pages.include?(@partner)

      @messages = @conversation ? @conversation.messages.order(:id).to_a : []
      mark_as_read @messages
    end

    @chats = chats
    location_ids = Favorite.where(user_id: current_user).pluck(:location_id).compact
    @chat_boxes = Location.unscoped.joins(:vertical_market_categories)
                          .where(id: location_ids, is_profile: true)
                          .reject { |box| @chats.any? { |chat| chat.business.nil? && chat.partner == box } }
    @chat_boxes |= [@partner] if @partner && @messages.empty? && can_write? # the one you're about to write to
  end

  # The chat itself starts with its first message, not when somebody opens the page.
  def send_message
    return head :forbidden unless can_write?

    message = Message.new(body: params.permit(message: :body).dig(:message, :body), sender: @me)
    return head :unprocessable_entity unless message.valid?

    @conversation = Conversation.lookup(@me.id, @partner.id)
    message.update!(conversation_id: @conversation.id)
    render_new_messages
  end

  def reload_messages
    render_new_messages
  end

  private
    def my_profile
      @my_profile ||= current_user.profile
    end

    # Your profile first, then the businesses you manage.
    def my_pages
      @my_pages ||= [my_profile, *current_user.managed_locations].uniq
    end

    # The two sides of the open chat. Yours is your profile, or with ?as= a business you manage.
    def set_chat
      @business = current_user.managed_locations.find { |page| page.slug == params[:as] } if params[:as].present?
      @me = params[:as].present? ? @business : my_profile
      @partner = Location.find_by(slug: params[:recipient].to_s)
      @conversation = Conversation.between(@me.id, @partner.id).first if @me && @partner
      # A business only answers, the member writes first: with ?as= the chat is already there.
      raise ActiveRecord::RecordNotFound if @partner.nil? || (params[:as].present? && @conversation.nil?)
    end

    def can_write?
      return false if @me == @partner

      @partner.is_profile || @partner.takes_messages?
    end
    helper_method :can_write?

    # The newest first. A chat whose other side was deleted since can't be opened any more.
    def chats
      ids = my_pages.map(&:id)
      conversations = Conversation.of(ids).to_a
      last_messages = Message.where(id: Message.where(conversation_id: conversations.map(&:id)).group(:conversation_id).select('MAX(id)')).index_by(&:conversation_id)
      unread = Message.unread_by(ids).group(:conversation_id).count
      pages = Location.where(id: conversations.flat_map { |conversation| [conversation.sender_id, conversation.recipient_id] }).index_by(&:id)

      list = conversations.filter_map do |conversation|
        me = my_pages.find { |page| page.id.in?([conversation.sender_id, conversation.recipient_id]) }
        partner = pages[conversation.other_id(me.id)]
        next unless partner && last_messages[conversation.id]

        Chat.new(partner, (me unless me == my_profile), last_messages[conversation.id], unread[conversation.id].to_i)
      end
      list.sort_by { |chat| -chat.last_message.id }
    end

    # What was written after the last message the page shows, by either side: a business can have several managers, and
    # the same chat can be open on a phone and on a computer.
    def render_new_messages
      messages = @conversation ? @conversation.messages.where('id > ?', params[:after].to_s.to_i).order(:id).to_a : []
      mark_as_read messages
      render json: messages.map { |message| { id: message.id, body: message.body, mine: message.sender_id == @me.id } }
    end

    def mark_as_read(messages)
      unread = messages.reject { |message| message.has_seen || message.sender_id == @me.id }
      Message.where(id: unread.map(&:id)).update_all(has_seen: true) if unread.any?
    end

    # The businesses and neighbourhoods whose messages you see. A business can have been deleted since.
    def businesses_and_areas
      current_user.managers.includes(:location).filter_map(&:location) + current_user.business_improvement_areas
    end

    def manager(conversation, managers)
      return false if managers.empty?
      managers.select do |manager| conversation.is_participant? manager end.first
    end
end
