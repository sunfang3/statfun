class DashboardsController < ApplicationController
  before_action :authenticate!
  before_action :set_klass

  def show
    @submissions = @klass.assignments.flat_map(&:submissions).select(&:persisted?)
    @total_students = @klass.students.count
    @submitted_count = @submissions.select(&:submitted?).count + @submissions.select(&:graded?).count
    @graded_count = @submissions.select(&:graded?).count
    @avg_grade = @submissions.select(&:graded?).map(&:grade).compact.then { |g| g.any? ? (g.sum.to_f / g.size).round(1) : nil }
  end

  private

  def set_klass
    @klass = if current_user.teacher?
      current_user.klasses.find(params[:klass_id])
    else
      current_user.enrolled_klasses.find(params[:klass_id])
    end
  end
end
