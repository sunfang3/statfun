class Submission < ApplicationRecord
  belongs_to :assignment
  belongs_to :user
  belongs_to :analysis, optional: true

  enum :status, { draft: 0, submitted: 1, graded: 2, returned: 3 }

  validates :user_id, uniqueness: { scope: :assignment_id, message: "你已提交过此作业" }
  validates :grade, numericality: { in: 0..100 }, allow_nil: true
end
