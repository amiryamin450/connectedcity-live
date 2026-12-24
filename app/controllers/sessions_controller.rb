class SessionsController < Devise::SessionsController
	layout 'application_v_2'
	before_action :verify_2factor, only: :create

	# Checks what's typed so far while the sign-in form stays on the page, so a wrong password or a late code loses
	# nothing (verify_two_factor.js.erb). When all is right the form is sent, and verify_2factor checks it again.
	def verify_two_factor
		@problem =
			if !valid_user? then :password
			elsif params[:otp].blank? then :no_code
			elsif !valid_code? then :code
			end
		# The first time, the person connects an authenticator app with a new key.
		@user.set_google_secret if @problem == :no_code && !@user.required_otp_for_login
	end

	def request_reset_2fa_code
		if valid_user?
			@user.reset_code = SecureRandom.hex
			@user.save!
			AuthenticationResetMailer.two_factor_qr(@user).deliver
			flash[:notice] = 'Reset email was sent. Please check your email for reset instructions.'
		else
			flash[:notice] = 'Invalid email or password'
		end

		render js: "window.location.replace('#{new_user_session_path}')"
	end

	def reset_2fa_code
		@user = User.where(reset_code: params[:id]).first
		if @user
			@user.required_otp_for_login = false
			@user.reset_code = nil
			@user.save!
			flash[:notice] = 'Please log in to connect your authenticator app again.'
		else
			flash[:danger] = 'This link was used already, or a newer one was sent. Please log in, or ask for a new link.'
		end
		redirect_to new_user_session_path
	end

	private

	def valid_user?
		@user = User.find_by_email(params.dig(:user, :email))
		@user&.valid_password?(params.dig(:user, :password))
	end

	# The app shows the code as "123 456", and some people type the space too.
	def valid_code?
		@user.google_secret_value.present? && @user.google_authentic?(params[:otp].to_s.gsub(/\D/, ''))
	end

	def verify_2factor
		if valid_user?
			if valid_code?
				unless @user.required_otp_for_login
					@user.required_otp_for_login = true
					@user.save!
				end
				return
			else
				sign_out @user
				params = {}
				flash[:danger] = "That code isn't right, or it's too old. Please log in again."
				redirect_to new_user_session_path
			end
		else
			flash[:danger] = "Invalid username or password"
			redirect_to new_user_session_path
		end
	end
end
