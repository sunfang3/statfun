class EnrollmentsController < ApplicationController
  before_action :authenticate!

  def create
    klass = Klass.find_by(invite_code: params[:invite_code]&.strip&.upcase)

    unless klass
      redirect_to klasses_path, alert: "邀请码无效"
      return
    end

    enrollment = klass.enrollments.new(user: current_user)
    if enrollment.save
      redirect_to klass_path(klass), notice: "成功加入班级「#{klass.name}」"
    else
      redirect_to klasses_path, alert: enrollment.errors.full_messages.join("；")
    end
  end

  def destroy
    enrollment = Enrollment.find(params[:id])
    klass = enrollment.klass

    if enrollment.user == current_user || klass.user == current_user
      enrollment.destroy
      redirect_to klasses_path, notice: "已退出班级"
    else
      redirect_to klasses_path, alert: "无权执行此操作"
    end
  end
end
