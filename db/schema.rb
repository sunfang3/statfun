# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_05_09_234123) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "hstore"
  enable_extension "pg_catalog.plpgsql"

  create_table "analyses", force: :cascade do |t|
    t.string "analysis_type", null: false
    t.jsonb "column_selections", default: {}, null: false
    t.datetime "created_at", null: false
    t.bigint "dataset_id", null: false
    t.jsonb "results", default: {}, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["dataset_id"], name: "index_analyses_on_dataset_id"
    t.index ["user_id"], name: "index_analyses_on_user_id"
  end

  create_table "datasets", force: :cascade do |t|
    t.boolean "built_in", default: false, null: false
    t.jsonb "column_metadata", default: []
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.jsonb "raw_data", default: {}
    t.integer "row_count", default: 0
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_datasets_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "name", null: false
    t.string "password_digest", null: false
    t.integer "role", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "analyses", "datasets"
  add_foreign_key "analyses", "users"
  add_foreign_key "datasets", "users"
end
