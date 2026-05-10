class SubmissionsController < ApplicationController
  before_action :authenticate!
  before_action :set_assignment

  def create
    if @assignment.closed?
      redirect_to klass_assignment_path(@klass, @assignment), alert: "作业已截止"
      return
    end

    @submission = @assignment.submissions.new(user: current_user, status: :submitted, submitted_at: Time.current)

    if params[:analysis_id].present?
      @submission.analysis_id = params[:analysis_id]
    end

    if @submission.save
      redirect_to klass_assignment_path(@klass, @assignment), notice: "作业提交成功"
    else
      redirect_to klass_assignment_path(@klass, @assignment), alert: @submission.errors.full_messages.join("；")
    end
  end

  def update
    @submission = @assignment.submissions.find(params[:id])

    if @submission.update(submission_params.merge(graded_at: Time.current, status: :graded))
      redirect_to klass_assignment_path(@klass, @assignment), notice: "评分已保存"
    else
      redirect_to klass_assignment_path(@klass, @assignment), alert: @submission.errors.full_messages.join("；")
    end
  end

  private

  def set_assignment
    @klass = if current_user.teacher?
      current_user.klasses.find(params[:klass_id])
    else
      current_user.enrolled_klasses.find(params[:klass_id])
    end
    @assignment = @klass.assignments.find(params[:assignment_id])
  end

  def submission_params
    params.require(:submission).permit(:grade, :feedback)
  end
end
