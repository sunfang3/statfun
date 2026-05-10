class User < ApplicationRecord
  has_secure_password

  has_many :datasets, dependent: :destroy
  has_many :analyses, dependent: :destroy
  has_many :klasses, dependent: :destroy
  has_many :enrollments, dependent: :destroy
  has_many :enrolled_klasses, through: :enrollments, source: :klass
  has_many :submissions, dependent: :destroy

  enum :role, { student: 0, teacher: 1 }

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.nil? }

  normalizes :email, with: -> { _1.strip.downcase }

  LOCKOUT_DURATION = 30.minutes
  MAX_LOGIN_ATTEMPTS = 5

  def locked?
    locked_at.present? && locked_at > LOCKOUT_DURATION.ago
  end

  def record_failed_attempt!
    increment!(:failed_attempts)
    update!(locked_at: Time.current) if failed_attempts >= MAX_LOGIN_ATTEMPTS
  end

  def reset_lockout!
    update!(failed_attempts: 0, locked_at: nil)
  end
end
