class SweepOrphanedUploadsJob < ApplicationJob
  MINIMUM_AGE = 1.day

  def perform
    service = ActiveStorage::Blob.service
    return unless service.is_a?(ActiveStorage::Service::DiskService)

    expected_root = if Rails.env.test?
      Rails.root.join("tmp/storage", "test-#{Process.pid}")
    else
      Rails.root.join("storage", "chat-uploads", Rails.env)
    end
    unless File.expand_path(service.root) == expected_root.to_s
      Rails.logger.warn("Skipped upload sweep: service root #{service.root} is not #{expected_root}")
      return
    end

    cutoff = MINIMUM_AGE.ago
    paths = Dir.to_enum(:glob, File.join(service.root, "??", "??", "*"))
    paths.each_slice(500) do |batch|
      old_files = batch.select { |path| File.file?(path) && File.mtime(path) < cutoff }
      keys = old_files.map { |path| File.basename(path) }
      known = ActiveStorage::Blob.where(key: keys).pluck(:key)
      (keys - known).each do |key|
        service.delete(key)
        Rails.logger.info("Swept orphaned upload: service=#{service.name} key=#{key}")
      end
    end
  end
end
