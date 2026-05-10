class Klass < ApplicationRecord
  belongs_to :user  # teacher who created the class
  has_many :enrollments, dependent: :destroy
  has_many :students, through: :enrollments, source: :user
  has_many :assignments, dependent: :destroy

  before_create :generate_invite_code

  validates :name, presence: true
  validates :invite_code, uniqueness: true

  private

  def generate_invite_code
    self.invite_code ||= loop do
      code = SecureRandom.alphanumeric(6).upcase
      break code unless Klass.exists?(invite_code: code)
    end
  end
end
