class CreateAssignments < ActiveRecord::Migration[8.1]
  def change
    create_table :assignments do |t|
      t.references :klass, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.references :dataset, foreign_key: true
      t.datetime :due_at
      t.integer :status, null: false, default: 0

      t.timestamps
    end
  end
end
