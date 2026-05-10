class DatasetImportJob < ApplicationJob
  queue_as :default

  def self.stage_file(uploaded_file)
    dir = Rails.root.join("tmp", "uploads")
    FileUtils.mkdir_p(dir)
    ext = File.extname(uploaded_file.original_filename)
    path = dir.join("#{SecureRandom.uuid}#{ext}")
    FileUtils.cp(uploaded_file.tempfile.path, path)
    path.to_s
  end

  def perform(dataset_id, file_path)
    dataset = Dataset.find(dataset_id)
    file = File.open(file_path)

    result = DatasetParser.new(file).call

    if result.success?
      dataset.update!(
        column_metadata: result.payload[:column_metadata],
        raw_data: result.payload[:raw_data],
        row_count: result.payload[:row_count],
        status: :ready
      )
    else
      dataset.update!(status: :error)
    end
  rescue => e
    dataset&.update!(status: :error)
  ensure
    file&.close
    File.delete(file_path) if file_path && File.exist?(file_path)
  end
end
