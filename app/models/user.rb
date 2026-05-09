class User < ApplicationRecord
  has_secure_password

  has_many :datasets, dependent: :destroy
  has_many :analyses, dependent: :destroy

  enum :role, { student: 0, teacher: 1 }

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.nil? }

  normalizes :email, with: -> { _1.strip.downcase }
end
