class Dataset < ApplicationRecord
  belongs_to :user
  has_many :analyses, dependent: :destroy

  enum :status, { pending: 0, ready: 1, error: 2 }

  validates :name, presence: true
  validates :column_metadata, presence: true, if: :ready?
  validates :raw_data, presence: true, if: :ready?

  scope :built_in, -> { where(built_in: true) }
  scope :user_uploaded, -> { where(built_in: false) }

  def columns
    column_metadata&.map { |col| col["name"] } || []
  end

  def column_type(name)
    col = column_metadata&.find { |c| c["name"] == name }
    col&.dig("type")
  end

  def values_for(column_name)
    raw_data&.dig(column_name) || []
  end

  def preview(limit = 20)
    return [] unless column_metadata && raw_data

    cols = columns
    (0...[[row_count, limit].min, 0].max).map do |i|
      cols.each_with_object({}) { |col, row| row[col] = raw_data.dig(col, i) }
    end
  end
end
