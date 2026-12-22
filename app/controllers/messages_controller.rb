class MessagesController < ApplicationController
  rate_limit to: 5, within: 1.minute, only: :create, with: :too_many_messages

  def create
    @room = Room.find_by!(slug: params[:room_id])
    submission = MessageSubmission.new(room: @room, attributes: message_params)
    @message = submission.message

    if submission.save
      reset_form = @room.messages.new

      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "message_form", partial: "messages/form",
            locals: { room: @room, message: reset_form }
          )
        end
        format.html { redirect_to room_path(@room), status: :see_other }
      end
    else
      status = submission.storage_failed? ? :service_unavailable : :unprocessable_entity
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "message_form", partial: "messages/form",
            locals: { room: @room, message: @message }
          ), status: status
        end
        format.html do
          @messages = @room.messages
            .with_attached_attachment
            .order(created_at: :desc, id: :desc)
            .limit(100)
            .to_a
            .reverse
          @stats = @room.activity_stats
          render "rooms/show", status: status
        end
      end
    end
  end

  private

  def too_many_messages
    @room = Room.find_by!(slug: params[:room_id])
    @message = @room.messages.new(params.fetch(:message, {}).permit(:author_name, :body))
    @message.errors.add(:base, t("rate_limits.messages.too_many_messages"))

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "message_form", partial: "messages/form",
          locals: { room: @room, message: @message }
        ), status: :too_many_requests
      end
      format.html { render plain: t("rate_limits.messages.too_many_messages"), status: :too_many_requests }
    end
  end

  def message_params
    params.expect(message: %i[author_name body attachment])
  end
end
