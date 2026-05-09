class CreateAnalyses < ActiveRecord::Migration[8.1]
  def change
    create_table :analyses do |t|
      t.references :dataset, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :analysis_type, null: false
      t.jsonb :column_selections, null: false, default: {}
      t.jsonb :results, null: false, default: {}

      t.timestamps
    end
  end
end
