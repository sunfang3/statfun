class AssignmentsController < ApplicationController
  before_action :authenticate!
  before_action :set_klass

  def index
    @assignments = @klass.assignments.order(created_at: :desc)
  end

  def new
    @assignment = @klass.assignments.new
  end

  def create
    @assignment = @klass.assignments.new(assignment_params)

    if @assignment.save
      redirect_to klass_assignments_path(@klass), notice: "作业发布成功"
    else
      flash.now[:alert] = @assignment.errors.full_messages.join("；")
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @assignment = @klass.assignments.find(params[:id])
    @submissions = @assignment.submissions.includes(:user, :analysis)
    @my_submission = @submissions.find_by(user: current_user)
  end

  def edit
    @assignment = @klass.assignments.find(params[:id])
  end

  def update
    @assignment = @klass.assignments.find(params[:id])

    if @assignment.update(assignment_params)
      redirect_to klass_assignment_path(@klass, @assignment), notice: "作业已更新"
    else
      flash.now[:alert] = @assignment.errors.full_messages.join("；")
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @assignment = @klass.assignments.find(params[:id])
    @assignment.destroy
    redirect_to klass_assignments_path(@klass), notice: "作业已删除"
  end

  private

  def set_klass
    @klass = if current_user.teacher?
      current_user.klasses.find(params[:klass_id])
    else
      current_user.enrolled_klasses.find(params[:klass_id])
    end
  end

  def assignment_params
    params.require(:assignment).permit(:title, :description, :dataset_id, :due_at, :status)
  end
end
