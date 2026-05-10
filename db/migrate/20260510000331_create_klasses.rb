class CreateKlasses < ActiveRecord::Migration[8.1]
  def change
    create_table :klasses do |t|
      t.string :name, null: false
      t.string :invite_code, null: false
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
    add_index :klasses, :invite_code, unique: true
  end
end
