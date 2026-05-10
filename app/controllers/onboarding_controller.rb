class OnboardingController < ApplicationController
  before_action :authenticate!
  before_action :ensure_teacher

  def show
    redirect_to klasses_path if current_user.klasses.any?
  end

  private

  def ensure_teacher
    redirect_to root_path unless current_user.teacher?
  end
end
