class Enrollment < ApplicationRecord
  belongs_to :klass
  belongs_to :user

  validates :user_id, uniqueness: { scope: :klass_id, message: "你已在该班级中" }
end
