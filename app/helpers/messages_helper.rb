module MessagesHelper
  # The red number: messages nobody has read yet.
  def unread_number(count)
    content_tag(:span, count, class: 'unread-number', title: pluralize(count, 'new message')) if count > 0
  end

  # "16:05" today, "Dec 28" before.
  def message_time(time)
    return time.strftime('%H:%M') if time.today?

    time.strftime(time.year == Time.current.year ? '%b %-d' : '%b %-d, %Y')
  end
end
