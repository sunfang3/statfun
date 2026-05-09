class RegistrationsController < ApplicationController
  skip_before_action :set_current_user, only: :create
  before_action :redirect_if_signed_in, only: %i[new create]

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      sign_in(@user)
      redirect_to root_path, notice: "注册成功"
    else
      flash.now[:alert] = @user.errors.full_messages.join("；")
      render :new, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:email, :name, :password, :password_confirmation, :role)
  end

  def redirect_if_signed_in
    redirect_to root_path if signed_in?
  end
end
