class SessionsController < ApplicationController
  skip_before_action :set_current_user, only: :create
  before_action :redirect_if_signed_in, only: %i[new create]

  def new
  end

  def create
    user = User.find_by(email: params[:email])

    if user&.locked?
      flash.now[:alert] = "邮箱或密码错误"
      render :new, status: :unprocessable_entity
      return
    end

    if user&.authenticate(params[:password])
      user.reset_lockout!
      sign_in(user)
      redirect_to session.delete(:return_to) || root_path, notice: "登录成功"
    else
      user&.record_failed_attempt!
      flash.now[:alert] = "邮箱或密码错误"
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    sign_out
    redirect_to new_session_path, notice: "已退出登录"
  end

  private

  def redirect_if_signed_in
    redirect_to root_path if signed_in?
  end
end
