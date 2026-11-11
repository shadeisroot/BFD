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

ActiveRecord::Schema[8.1].define(version: 2026_11_11_111517) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "drill_participations", force: :cascade do |t|
    t.bigint "drill_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "attended", default: false, null: false
    t.index ["drill_id", "user_id"], name: "index_drill_participations_on_drill_id_and_user_id", unique: true
    t.index ["drill_id"], name: "index_drill_participations_on_drill_id"
    t.index ["user_id"], name: "index_drill_participations_on_user_id"
  end

  create_table "drills", force: :cascade do |t|
    t.string "title", limit: 100, null: false
    t.text "description"
    t.datetime "held_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "drill_type", limit: 30
    t.datetime "ends_at"
    t.string "location", limit: 200
    t.string "team_number"
    t.bigint "leader_id"
    t.index ["leader_id"], name: "index_drills_on_leader_id"
  end

  create_table "incident_participations", force: :cascade do |t|
    t.bigint "incident_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["incident_id", "user_id"], name: "index_incident_participations_on_incident_id_and_user_id", unique: true
    t.index ["incident_id"], name: "index_incident_participations_on_incident_id"
    t.index ["user_id"], name: "index_incident_participations_on_user_id"
  end

  create_table "incidents", force: :cascade do |t|
    t.string "incident_number"
    t.datetime "occurred_at"
    t.string "incident_description", limit: 200
    t.string "address", limit: 200
    t.integer "compensation"
    t.string "vejle_incident_number", limit: 50
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["incident_number"], name: "index_incidents_on_incident_number", unique: true
    t.check_constraint "compensation >= 0", name: "compensation_non_negative"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "password_digest", null: false
    t.string "name", null: false
    t.string "address"
    t.string "phone"
    t.string "email", null: false
    t.date "date_of_birth"
    t.string "radio_number"
    t.string "team_number"
    t.string "crew_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role", default: 0, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "drill_participations", "drills"
  add_foreign_key "drill_participations", "users"
  add_foreign_key "drills", "users", column: "leader_id"
  add_foreign_key "incident_participations", "incidents"
  add_foreign_key "incident_participations", "users"
  add_foreign_key "sessions", "users"
end
