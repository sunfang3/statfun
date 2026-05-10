class AnalysesController < ApplicationController
  before_action :authenticate!
  before_action :set_dataset

  def new
  end

  def create
    results_json = params[:results_json]
    if results_json.blank?
      render json: { error: "分析结果为空" }, status: :unprocessable_entity
      return
    end

    parsed = JSON.parse(results_json)
    if parsed["error"]
      render json: { error: parsed["error"] }, status: :unprocessable_entity
      return
    end

    @analysis = current_user.analyses.create!(
      dataset: @dataset,
      analysis_type: params[:analysis_type],
      column_selections: JSON.parse(params[:column_selections] || "{}"),
      results: parsed
    )

    render turbo_stream: turbo_stream.replace(
      "analysis-results",
      partial: "analyses/results",
      locals: { analysis: @analysis }
    )
  rescue JSON::ParserError
    render json: { error: "数据格式错误" }, status: :unprocessable_entity
  end

  def show
    @analysis = current_user.analyses.find(params[:id])
  end

  private

  def set_dataset
    @dataset = Dataset.find(params[:dataset_id])
    unless @dataset.built_in? || @dataset.user == current_user
      raise ActiveRecord::RecordNotFound
    end
  end
end
