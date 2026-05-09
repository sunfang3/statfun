class Analysis < ApplicationRecord
  belongs_to :dataset
  belongs_to :user

  validates :analysis_type, presence: true
  validates :column_selections, presence: true
  validates :results, presence: true
end
