class Assignment < ApplicationRecord
  belongs_to :klass
  belongs_to :dataset, optional: true
  has_many :submissions, dependent: :destroy

  enum :status, { draft: 0, open: 1, closed: 2 }

  validates :title, presence: true

  scope :active, -> { where(status: :open).where("due_at IS NULL OR due_at > ?", Time.current) }
end
