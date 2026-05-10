class CreateSubmissions < ActiveRecord::Migration[8.1]
  def change
    create_table :submissions do |t|
      t.references :assignment, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :analysis, foreign_key: true
      t.integer :status, null: false, default: 0
      t.integer :grade
      t.text :feedback
      t.datetime :submitted_at
      t.datetime :graded_at

      t.timestamps
    end
    add_index :submissions, [:assignment_id, :user_id], unique: true
  end
end
