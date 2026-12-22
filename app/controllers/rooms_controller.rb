class RoomsController < ApplicationController
  def show
    @room = Room.find_by!(slug: params[:id])
    @messages = @room.messages
      .with_attached_attachment
      .order(created_at: :desc, id: :desc)
      .limit(100)
      .to_a
      .reverse
    @message = @room.messages.new
    @stats = @room.activity_stats
  end
end
