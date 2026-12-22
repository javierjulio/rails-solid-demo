class DiscardFailedUploadJob < ApplicationJob
  retry_on IOError, SystemCallError, ActiveStorage::IntegrityError,
    wait: :polynomially_longer, attempts: 5

  def perform(service_name, key)
    ActiveStorage::Blob.services.fetch(service_name).delete(key)
  end
end
