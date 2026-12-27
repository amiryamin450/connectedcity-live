class VideoCallsController < ActionController::Base
  # Calls between a member and a business's managers. Everyone in them is signed in, and only sees and changes the
  # calls they're in themselves.
  before_action :authenticate_user!

  rescue_from(CanCan::AccessDenied) { head :forbidden }

  def get_vonage_token
    @location = Location.find(params[:location_id])
    authorize! :read, @location # not for a private profile
    session_id = vonage.get_session_id
    token = vonage.get_token(session_id)
    users = @location.users.where("users.id != ?", current_user.id)
    if users.present?
      users.each  do|user|
          video_call = VideoCall.find_by_user_business_id_and_user_call_id(user.id, current_user.id)
          if video_call.present? 
            video_call.update(session_id: session_id, status: "request_calling", token: token, location_id: @location.id)
          else
            VideoCall.create(user_business_id: user.id, user_call_id: current_user.id, session_id: session_id, status: "request_calling", token: token, location_id: @location.id)
          end
        end
    end
    render json: { session_id: session_id, token: token }
  end

  def call_request 
    video_calls = VideoCall.where(user_business_id: current_user.id, status: "request_calling")
    list_call = []
    if video_calls.present?
      # token vonage.generate_broadcast_token(params[:session_id])
      video_calls.each do |vd| 
        full_name = User.find(vd.user_call_id).first_name + " "+ User.find(vd.user_call_id).last_name
        list_call << {session_id: vd.session_id, status: vd.status, user_call_id: vd.user_call_id, user_name: full_name, token: vd.token}
      end
      render json:{ list_user_call: list_call }
    else
      render json:{ list_user_call: list_call }
    end
    
  end

  def get_status_from_session
    status = []
    video_calls = own_calls.where(session_id: params[:session_id])
    if video_calls.present?
      status = video_calls.pluck(:status)
    end
    render json:{status: status}
  end
  
  def set_status_call
    if params[:session_id].present?
      own_calls.where(session_id: params[:session_id]).update_all(status: params[:status])
    elsif params[:accept]
      video_call = own_calls.find_by!(user_business_id: params[:user_business_id], user_call_id: params[:user_call_id])
      video_call.update_attribute(:status,params[:status])
      session_id = video_call.session_id
      VideoCall.where(session_id: session_id).where("video_calls.id != ?",video_call.id).update_all(status: "available")
    else
      video_call = own_calls.find_by!(user_business_id: params[:user_business_id], user_call_id: params[:user_call_id])
      video_call.update_attribute(:status,params[:status])
    end
   
    render json:{}
  end

  def get_status_from_location
    video_calls = VideoCall.where(location_id: params[:location_id])
    location = Location.find_by_id(params[:location_id])
    if video_calls.present?
      if video_calls.pluck(:status).include?("accept_call")
        return render json: {user_available_call: false, location_available_call: location.available_call}
      elsif video_calls.pluck(:status).include?("request_calling")
        return render json: {user_available_call: false, location_available_call: location.available_call}
      else
        return render json: {user_available_call: true, location_available_call: location.available_call}
      end
    end
    render json:{user_available_call: true, location_available_call: location.available_call}
  end

  def set_available_call_location
    location = Location.find(params[:location_id])
    authorize! :update, location
    location.update_attribute(:available_call, params[:status_available])
    render json:{status: "success"}
  end

  def get_available_call_location
    location = Location.find_by_id(params[:location_id])
    render json:{available_call: location.available_call}
  end
  
  def vonage
    @vonage ||= VonageService.new
  end

  private

  # The calls this person made or received.
  def own_calls
    VideoCall.where(user_call_id: current_user.id).or(VideoCall.where(user_business_id: current_user.id))
  end
end
