class MessagesController < ApplicationController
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

  def message_params
    params.expect(message: %i[author_name body attachment])
  end
end
