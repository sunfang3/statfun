class AddLockoutToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :failed_attempts, :integer, null: false, default: 0
    add_column :users, :locked_at, :datetime
  end
end
