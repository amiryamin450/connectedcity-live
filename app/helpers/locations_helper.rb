module LocationsHelper

  def display_phone(check_field, display_field, label, location)
    content_tag(:div, content_tag(:strong, "#{label}: ") + location.send(display_field)) if location.send(check_field) and location.send(display_field).present?
  end

  def display_profile_field(field, label)
    content_tag(:div, content_tag(:strong, "#{label}: ") + @location.send(field)) if @location.send(field).present?
  end

  # "Visit us online!". Many websites were typed without the "http://"; what is no web address (a script, a single word)
  # is no link.
  def website_link(location)
    url = location.website_url.to_s.strip
    url = "http://#{url}" if url.match?(/\A[^:\s]+\.[^:\s]+/)
    outside_link 'Visit us online!', url
  end

  def show_save_button?(user_signed_in, vertical_markets_present)
  	vertical_markets_present unless !vertical_markets_present
  end

  def show_edit_button?(user_signed_in, current_user, location = nil)
    if location.is_profile
      false
    elsif user_signed_in and current_user.has_role? :admin
      true
    elsif user_signed_in and location and current_user.can_manage_location? location
      true
    else
      false
    end
  end

  # A business's own managers read its messages, they don't need the button.
  def show_message_button?(location)
    user_signed_in? && location&.takes_messages? && !location.user_ids.include?(current_user.id)
  end

  def show_claim_button?(user_signed_in, location)
    unless location.claim_pending or location.user_ids.present?
      return true if user_signed_in
    end

    false
  end

  def show_release_business_button?(user_signed_in, current_user, location)
    true if user_signed_in and location.user_ids.any? and location.user_ids.include?(current_user.id) && location.claim_pending?
  end

  def show_claim_pending?(user_signed_in, current_user, location)
    true if user_signed_in and location.user_ids.any? and location.user_ids.include?(current_user.id) && location.claim_pending?
  end

  # Opens the chat with the business in "Messaging".
  def render_message_button(location)
    link_to "Send a message", chat_path(location.slug), class: "btn btn-mini btn-success" if show_message_button?(location)
  end

  def render_login_popup
    link_to(image_tag("button_follow.jpg", class: "follow_button_image"), "#", role: "button", data: { toggle: "modal", target: "#login_for_save" })
  end

  def render_claim_button_for_modal
    link_to "Claim Business", "#", class: 'btn btn-mini btn-success', role: "button", data: { toggle: "modal", target: "#claim_login" }
  end

  def render_claim_pending(user_signed_in, current_user, location)
    return '<span class="btn btn-mini btn-info">Claim Pending</span>
    <div class="processing-claim">
      We have recieved your claim and are processing it.
    </div>' if show_claim_pending?(user_signed_in, current_user, location)
  end

  def get_collection(class_name, object_field, condition_key, object)
    case class_name.name
    when "Province"
      if(!object.country.present? || !object.send(object_field).present?)
        return []
      end
      return class_name.where(condition_key => object.send(object_field).id) 
    when "Municipality"
      if(!object.country.present? || !object.send(object_field).present? || !object.province.present?)
        return []
      end
      return class_name.where(condition_key => object.send(object_field).id)
    when "City"
      if(!object.country.present? || !object.province.present? || !object.municipality.present? || !object.send(object_field).present?)
        return []
      end
      return class_name.where(condition_key => object.send(object_field).id)
    when "District"
      if(!object.country.present? || !object.province.present? || !object.municipality.present? || !object.city.present? || !object.send(object_field).present?)
        return []
      end
        return class_name.where(condition_key => object.send(object_field).id)
    when "Neighborhood"
      if(!object.country.present? || !object.province.present? || !object.municipality.present? || !object.city.present? || !object.district.present? )
        return []
      elsif object.send(object_field).present?
        return class_name.where(condition_key => object.send(object_field).id) 
      end
      return []
    else
      return []
    end
  end
end
