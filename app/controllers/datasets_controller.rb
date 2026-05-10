class DatasetsController < ApplicationController
  before_action :authenticate!

  SYNC_THRESHOLD = 200.kilobytes

  def index
    @datasets = current_user.datasets.order(created_at: :desc)
    @built_in_datasets = Dataset.built_in.order(:name)
  end

  def new
    @dataset = current_user.datasets.new
  end

  def create
    file = params[:dataset]&.dig(:file)

    if file.blank?
      redirect_to new_dataset_path, alert: "请选择文件"
      return
    end

    @dataset = current_user.datasets.new(name: File.basename(file.original_filename, ".*"))

    if large_file?(file)
      process_async(file)
    else
      process_sync(file)
    end
  end

  def show
    @dataset = Dataset.find(params[:id])
    unless @dataset.built_in? || @dataset.user == current_user
      raise ActiveRecord::RecordNotFound
    end
  end

  def destroy
    @dataset = current_user.datasets.find(params[:id])
    @dataset.destroy
    redirect_to datasets_path, notice: "数据已删除"
  end

  private

  def large_file?(file)
    return true if file.size > SYNC_THRESHOLD
    false
  end

  def process_async(file)
    @dataset.status = :pending

    if @dataset.save
      staged_path = DatasetImportJob.stage_file(file)
      DatasetImportJob.perform_later(@dataset.id, staged_path)
      redirect_to dataset_path(@dataset), notice: "数据正在后台处理中，请稍后刷新页面"
    else
      redirect_to new_dataset_path, alert: @dataset.errors.full_messages.join("；")
    end
  end

  def process_sync(file)
    result = DatasetParser.new(file).call

    if result.success?
      @dataset.assign_attributes(
        column_metadata: result.payload[:column_metadata],
        raw_data: result.payload[:raw_data],
        row_count: result.payload[:row_count],
        status: :ready
      )

      if @dataset.save
        redirect_to dataset_path(@dataset), notice: "数据导入成功"
      else
        redirect_to new_dataset_path, alert: @dataset.errors.full_messages.join("；")
      end
    else
      flash.now[:alert] = result.error
      render :new, status: :unprocessable_entity
    end
  end
end
