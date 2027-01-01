module UserHelper
  # Under the email box on the form for admins: when an address starts to count.
  def email_hint(user)
    if user.new_record?
      'We send them an email with a link. They can sign in once they open it.'
    elsif user.pending_reconfirmation?
      "#{user.unconfirmed_email} takes its place once they open the link in the email we sent there."
    else
      'A new address counts once they open the link in the email we send there.'
    end
  end
end
