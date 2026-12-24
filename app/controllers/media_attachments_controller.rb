class MediaAttachmentsController < ApplicationController
  before_action :set_location, except: [:vonage_archive_callback, :get_livestream_token]
  # Everything but looking at media is for the business's managers and admins. load_and_authorize_resource can't tell
  # for the recording and live video actions: their addresses have no media :id, so it only asks about media in
  # general, and anyone passes that, signed in or not.
  before_action :authorize_managing, except: [:index, :show, :vonage_archive_callback, :get_livestream_token]
  load_resource :location
  skip_load_resource :location, only: [:vonage_archive_callback, :get_vonage_token, :get_broadcast_token, :get_livestream_token]
  load_and_authorize_resource :media_attachment, through: [:location]
  skip_load_and_authorize_resource :media_attachment, only: [:vonage_archive_callback, :get_vonage_token, :get_broadcast_token, :get_livestream_token]
  PER_PAGE = 5

  layout "application_v_2"

  def index
    @media_attachments = @location.media_attachments.order('created_at DESC').page(params[:page]).per(PER_PAGE)
  end

  def show
    @other_media = @location.media_attachments.order("created_at ASC").all - [@media_attachment]

    @vertical_market = @location.vertical_market_categories&.first&.vertical_market
    add_breadcrumb '<i class="icon-home"></i> Home'.html_safe, @base_path
    add_breadcrumb @vertical_market&.name, "#{@base_path}guide/#{@vertical_market&.slug}"

    add_breadcrumb @location.broker.name, "#{@base_path}business/#{@location.broker.slug}" if @location.broker.present?
    add_breadcrumb @location.name, location_path(@location)
    add_breadcrumb 'Media'

  end

  def new
    @is_location_normal = @location.hall_id.blank? && @location.councillor_id.blank? && @location.commissioner_id.blank?
    @is_municipality = !@is_location_normal || @location.slug === 'city-of-vancouver'
    @vertical_market = @location.vertical_market_categories.first.vertical_market if @location.vertical_market_categories.size > 0
    if [164, 174].include?(@vertical_market&.id)
      names = @vertical_market.id === 164 ? 'Provincial Updates' : 'Federal Updates'
      @categories_news = Category.where(name: names)
    end
    @media_attachment = @location.media_attachments.new

    render layout: 'application_v_2'
  end

  def new_youtube_video
    @media_attachment = @location.media_attachments.new

    render layout: 'application_v_2'
  end

  def edit
  end

  def create
    @media_attachment = @location.media_attachments.new(media_attachment_params)
    if @media_attachment.save
      if @media_attachment.youtube_source?
        redirect_to location_media_attachment_path(@location, @media_attachment)
      else
        @media_attachment.update_attribute(:is_draft, true)

        render action: :preview
      end      
    else
      render action: media_attachment_params.key?(:attachment) ? :new_youtube_video : :new
    end
  end

  def update
    if @media_attachment.update(media_attachment_params)
      @media_attachment.update_attribute(:is_draft, false)
      redirect_to [@location, @media_attachment], notice: 'Media Attachment was successfully updated.'
    else
      render action: :edit
    end
  end

  def preview
    @media_attachment = @location.media_attachments.find(params[:media_attachment_id])
  end

  def destroy
    @media_attachment.destroy
    redirect_to location_media_attachments_url
  end

  def start_archive
    archive = vonage.create_archive(params)
    if archive.present?
      media_attachment = @location.media_attachments.new(
        is_draft: true,
        is_stream_video: true,
        title: params[:media_attachment][:title],
        description: params[:media_attachment][:description]
      )

      if media_attachment.save
        if media_attachment.videos.present?
          media_attachment.videos.destroy_all
        end
        video = media_attachment.videos.create(
          archive_id: archive.id,
          session_id: archive.sessionId,
          has_audio: archive.hasAudio,
          has_video: archive.hasVideo,
          status: archive.status,
        )
        if params[:thumbnail].present?
          video.thumbnail = params[:thumbnail]
          video.save
        end
        head :created
      else
        head :unprocessable_entity
      end
    else
      render json: {msg: "Failed to connect to OpenTok"}, status: :error
    end
  end

  def pause_archive
    video = managed_video(archive_id: params[:archive_id])
    archive = vonage.stop_archive(params)
    video.update_attribute(:status, "stopped") if video.present?

    render json: {media_attachment_id: video.media_attachment.id}, status: :ok
  end

  def stop_archive
    video = managed_video(archive_id: params[:archive_id])
    archive = vonage.stop_archive(params)
    video.update_attribute(:status, "stopped") if video.present?

    render json: {video_id: video.id}, status: :ok
  end

  def start_broadcast
    broadcast = vonage.start_broadcast(params)
    archive = vonage.create_archive(params)

    if broadcast.present?
      media_attachment = @location.media_attachments.new(
      is_draft: false,
      is_stream_video: true,
      title: params[:media_attachment][:title],
      description: params[:media_attachment][:description]
    )
      if media_attachment.save
        video = media_attachment.videos.create(
          archive_id: archive.id,
          broadcast_id: broadcast.id,
          session_id: broadcast.sessionId,
          status: broadcast.status,
          livestream: true
        )
        render json: {broadcast_id: broadcast.id, archive_id: archive.id}, status: :ok
      else
        head :unprocessable_entity
      end
    else
      render json: {msg: "Failed to connect to OpenTok"}, status: :error
    end
  end

  def stop_broadcast
    video = managed_video(broadcast_id: params[:broadcast_id])
    broadcast = vonage.stop_broadcast(params[:broadcast_id])
    if video.present?
      archive = vonage.stop_archive({archive_id: video.archive_id})
      video.update(status: 'stopped', livestream: false)
    end
    render json: {broadcast: broadcast.to_json}, status: :ok
  end

  def vonage_archive_callback
    video = Video.find_by_archive_id(params[:id])

    if video.present?
      video.update_attribute(:status, params[:status])
      if params[:status] == "uploaded"
        url = "#{FileStorage.base_url}/#{ENV['VONAGE_API_KEY']}/#{video.archive_id}/archive.mp4"
        video.update_attribute(:video_url, url)
      end
    end
    head :ok
  end

  def get_vonage_token
    session_id = vonage.get_session_id
    token = vonage.get_token(session_id)
    render json: { session_id: session_id, token: token }
  end

  def get_broadcast_token
    session_id = vonage.get_session_id
    token = vonage.generate_broadcast_token(session_id)
    render json: { session_id: session_id, token: token }
  end

  # For anyone watching a live video, signed in or not. The token only lets them watch, and only what's live now.
  def get_livestream_token
    video = Video.find_by!(session_id: params[:session_id], livestream: true)
    render json: { token: vonage.generate_viewer_token(video.session_id) }
  end

  def vonage
    @vonage ||= VonageService.new
  end

  private

  def set_location
    @location ||= Location.unscoped.friendly.find(params[:location_id])
  end

  def authorize_managing
    authorize! :update, @location
  end

  # The recording or live video with this Vonage id. Managing the business in the address isn't enough: the video could
  # be another business's.
  def managed_video(vonage_id)
    video = Video.find_by(vonage_id)
    authorize! :update, video.media_attachment if video
    video
  end

  def media_attachment_params
    params.require(:media_attachment).permit(:attachment, :attachment_html, :title, :thumb_url, :media_source_id, :media_source, :is_stream_video, :archive_id, :session_id, :description, :is_draft, :category_id, :latitude, :longitude)
  end
end
