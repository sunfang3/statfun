module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :set_current_user
    helper_method :signed_in?, :current_user
  end

  def sign_in(user)
    session[:user_id] = user.id
    Current.user = user
  end

  def sign_out
    session.delete(:user_id)
    Current.user = nil
  end

  def signed_in?
    Current.user.present?
  end

  def current_user
    Current.user
  end

  def authenticate!
    unless signed_in?
      session[:return_to] = request.fullpath if request.get?
      redirect_to new_session_path, alert: "请先登录"
    end
  end

  private

  def set_current_user
    Current.user = User.find_by(id: session[:user_id])
  end
end
