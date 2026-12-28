# Forgetting a password and choosing a new one, in the same look as signing in.
class PasswordsController < Devise::PasswordsController
  layout 'application_v_2'
end
