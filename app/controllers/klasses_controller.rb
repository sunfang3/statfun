class KlassesController < ApplicationController
  before_action :authenticate!
  before_action :ensure_teacher, except: [:index]

  def index
    if current_user.teacher?
      @klasses = current_user.klasses.order(created_at: :desc)
    else
      @klasses = current_user.enrolled_klasses.order(created_at: :desc)
    end
  end

  def new
    @klass = current_user.klasses.new
  end

  def create
    @klass = current_user.klasses.new(klass_params)

    if @klass.save
      redirect_to klass_path(@klass), notice: "班级创建成功"
    else
      flash.now[:alert] = @klass.errors.full_messages.join("；")
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @klass = find_klass
    @enrollments = @klass.enrollments.includes(:user)
  end

  def destroy
    @klass = find_klass
    @klass.destroy
    redirect_to klasses_path, notice: "班级已删除"
  end

  private

  def find_klass
    if current_user.teacher?
      current_user.klasses.find(params[:id])
    else
      current_user.enrolled_klasses.find(params[:id])
    end
  end

  def ensure_teacher
    unless current_user.teacher?
      redirect_to root_path, alert: "仅教师可执行此操作"
    end
  end

  def klass_params
    params.require(:klass).permit(:name)
  end
end
