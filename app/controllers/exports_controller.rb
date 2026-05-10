class ExportsController < ApplicationController
  before_action :authenticate!

  def create
    @analysis = current_user.analyses.find(params[:analysis_id])
    render :report, layout: "print"
  end
end
