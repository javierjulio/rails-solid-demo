class MessageSubmission
  class UploadFailed < StandardError
  end

  attr_reader :message

  def initialize(room:, attributes:)
    attributes = attributes.to_h.symbolize_keys
    @upload = attributes.delete(:attachment).presence
    @message = room.messages.new(attributes.merge(kind: :human))
  end

  def save
    if @upload && !@upload.respond_to?(:tempfile)
      message.errors.add(:attachment, "must be a file")
      return false
    end

    message.attachment = @upload if @upload
    return false unless message.valid?
    return message.save unless @upload

    service_name = message.attachment.blob.service_name
    key = SecureRandom.base36(ActiveStorage::Blob::MINIMUM_TOKEN_LENGTH)

    Message.transaction(requires_new: true) do |transaction|
      transaction.after_rollback { discard_upload(service_name, key) }
      blob = upload_blob(key, service_name)
      message.attachment = blob
      message.save!
    end
    true
  rescue UploadFailed
    @storage_failed = true
    message.attachment = nil
    message.errors.add(:base, "File upload failed. Try again and choose the file again.")
    false
  end

  def storage_failed?
    @storage_failed == true
  end

  private

  def upload_blob(key, service_name)
    @upload.tempfile.rewind
    ActiveStorage::Blob.create_and_upload!(
      key: key,
      io: @upload.tempfile,
      filename: @upload.original_filename,
      content_type: @upload.content_type,
      service_name: service_name
    )
  rescue IOError, SystemCallError, ActiveStorage::IntegrityError => error
    Rails.logger.warn("Chat upload failed: #{error.class}")
    raise UploadFailed, "Storage write failed"
  end

  def discard_upload(service_name, key)
    return if DiscardFailedUploadJob.perform_later(service_name, key)

    Rails.logger.error("Chat upload cleanup was not queued: service=#{service_name} key=#{key}")
  rescue StandardError => error
    Rails.logger.error("Chat upload cleanup was not queued: service=#{service_name} key=#{key} error=#{error.class}")
  end
end
