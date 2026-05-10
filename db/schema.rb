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

ActiveRecord::Schema[8.1].define(version: 2026_05_10_011138) do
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

  create_table "assignments", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "dataset_id"
    t.text "description"
    t.datetime "due_at"
    t.bigint "klass_id", null: false
    t.integer "status", default: 0, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["dataset_id"], name: "index_assignments_on_dataset_id"
    t.index ["klass_id"], name: "index_assignments_on_klass_id"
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

  create_table "enrollments", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "klass_id", null: false
    t.integer "role", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["klass_id", "user_id"], name: "index_enrollments_on_klass_id_and_user_id", unique: true
    t.index ["klass_id"], name: "index_enrollments_on_klass_id"
    t.index ["user_id"], name: "index_enrollments_on_user_id"
  end

  create_table "klasses", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "invite_code", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["invite_code"], name: "index_klasses_on_invite_code", unique: true
    t.index ["user_id"], name: "index_klasses_on_user_id"
  end

  create_table "submissions", force: :cascade do |t|
    t.bigint "analysis_id"
    t.bigint "assignment_id", null: false
    t.datetime "created_at", null: false
    t.text "feedback"
    t.integer "grade"
    t.datetime "graded_at"
    t.integer "status", default: 0, null: false
    t.datetime "submitted_at"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["analysis_id"], name: "index_submissions_on_analysis_id"
    t.index ["assignment_id", "user_id"], name: "index_submissions_on_assignment_id_and_user_id", unique: true
    t.index ["assignment_id"], name: "index_submissions_on_assignment_id"
    t.index ["user_id"], name: "index_submissions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_at"
    t.string "name", null: false
    t.string "password_digest", null: false
    t.integer "role", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "analyses", "datasets"
  add_foreign_key "analyses", "users"
  add_foreign_key "assignments", "datasets"
  add_foreign_key "assignments", "klasses"
  add_foreign_key "datasets", "users"
  add_foreign_key "enrollments", "klasses"
  add_foreign_key "enrollments", "users"
  add_foreign_key "klasses", "users"
  add_foreign_key "submissions", "analyses"
  add_foreign_key "submissions", "assignments"
  add_foreign_key "submissions", "users"
end
