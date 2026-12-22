class RoomSignalsChannel < ApplicationChannel
  def subscribed
    @room = Room.find_by(slug: params[:room_slug])

    if @room
      stream_for @room
    else
      reject
    end
  end

  def typing(data)
    return unless @room

    name = data["name"].to_s.squish.first(40)
    client = data["client"].to_s.first(64)
    return if name.blank? || client.blank?

    self.class.broadcast_to(@room, type: "typing", name: name, client: client)
  end
end
