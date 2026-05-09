class CreateDatasets < ActiveRecord::Migration[8.1]
  def change
    create_table :datasets do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.jsonb :column_metadata, default: []
      t.jsonb :raw_data, default: {}
      t.integer :row_count, default: 0
      t.integer :status, null: false, default: 0
      t.boolean :built_in, null: false, default: false

      t.timestamps
    end
  end
end
