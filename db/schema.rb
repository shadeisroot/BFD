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

ActiveRecord::Schema[8.1].define(version: 2026_12_22_180000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "drill_attendances", force: :cascade do |t|
    t.bigint "drill_id", null: false
    t.bigint "user_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "held_at"
    t.string "location"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["drill_id", "user_id"], name: "index_drill_attendances_on_drill_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_drill_attendances_on_user_id"
  end

  create_table "drills", force: :cascade do |t|
    t.string "title", limit: 100, null: false
    t.string "description", limit: 280
    t.datetime "held_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "drill_type", limit: 30
    t.datetime "ends_at"
    t.string "location", limit: 200
    t.bigint "leader_id"
    t.integer "hours", null: false
    t.index ["leader_id"], name: "index_drills_on_leader_id"
  end

  create_table "incident_participations", force: :cascade do |t|
    t.bigint "incident_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role", default: 0, null: false
    t.bigint "vehicle_id"
    t.boolean "drove", default: false, null: false
    t.integer "seat"
    t.boolean "from_start", default: true, null: false
    t.integer "paid_hours"
    t.boolean "later_leader", default: false, null: false
    t.boolean "later_drove", default: false, null: false
    t.bigint "team_id"
    t.index ["incident_id", "user_id"], name: "index_incident_participations_on_incident_id_and_user_id", unique: true
    t.index ["incident_id", "vehicle_id", "seat"], name: "index_incident_participations_one_person_per_seat", unique: true, where: "((vehicle_id IS NOT NULL) AND (seat IS NOT NULL))"
    t.index ["incident_id", "vehicle_id"], name: "index_incident_participations_one_driver_per_vehicle", unique: true, where: "(drove AND (vehicle_id IS NOT NULL))"
    t.index ["incident_id"], name: "index_incident_participations_on_incident_id"
    t.index ["incident_id"], name: "index_incident_participations_one_leader", unique: true, where: "(role = 3)"
    t.index ["team_id"], name: "index_incident_participations_on_team_id"
    t.index ["user_id"], name: "index_incident_participations_on_user_id"
    t.index ["vehicle_id"], name: "index_incident_participations_on_vehicle_id"
    t.check_constraint "paid_hours IS NULL OR paid_hours >= 0", name: "paid_hours_non_negative"
  end

  create_table "incident_swaps", force: :cascade do |t|
    t.bigint "incident_id", null: false
    t.string "clock", limit: 5, null: false
    t.bigint "out_user_id", null: false
    t.bigint "in_user_id"
    t.integer "out_hours", null: false
    t.integer "in_hours"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["in_user_id"], name: "index_incident_swaps_on_in_user_id"
    t.index ["incident_id"], name: "index_incident_swaps_on_incident_id"
    t.index ["out_user_id"], name: "index_incident_swaps_on_out_user_id"
    t.check_constraint "out_hours >= 0 AND (in_hours IS NULL OR in_hours >= 0)", name: "swap_hours_non_negative"
  end

  create_table "incidents", force: :cascade do |t|
    t.integer "incident_number"
    t.datetime "occurred_at"
    t.string "incident_description", limit: 200
    t.string "address", limit: 200
    t.integer "compensation"
    t.string "vejle_incident_number", limit: 50
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "category_id"
    t.jsonb "seats_after", default: {}, null: false
    t.time "departed_at"
    t.time "arrived_at"
    t.index "incident_number, ((EXTRACT(year FROM ((occurred_at AT TIME ZONE 'UTC'::text) AT TIME ZONE 'Europe/Copenhagen'::text)))::integer)", name: "index_incidents_on_number_and_year", unique: true
    t.index ["category_id"], name: "index_incidents_on_category_id"
    t.check_constraint "compensation >= 0", name: "compensation_non_negative"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "remember_me", default: false, null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "slides", force: :cascade do |t|
    t.string "title", limit: 60, null: false
    t.string "text", limit: 150
    t.integer "position", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "teams", force: :cascade do |t|
    t.string "name", limit: 30, null: false
    t.string "color", limit: 20, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_teams_on_lower_name", unique: true
  end

  create_table "time_entries", force: :cascade do |t|
    t.string "kind", null: false
    t.date "occurred_on", null: false
    t.string "description", null: false
    t.bigint "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_time_entries_on_created_by_id"
    t.index ["occurred_on"], name: "index_time_entries_on_occurred_on"
  end

  create_table "time_entry_participants", force: :cascade do |t|
    t.bigint "time_entry_id", null: false
    t.bigint "user_id", null: false
    t.integer "hours", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["time_entry_id", "user_id"], name: "index_time_entry_participants_on_time_entry_id_and_user_id", unique: true
    t.index ["time_entry_id"], name: "index_time_entry_participants_on_time_entry_id"
    t.index ["user_id"], name: "index_time_entry_participants_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "password_digest", null: false
    t.string "name", null: false
    t.string "address", limit: 100
    t.string "phone", limit: 30
    t.string "email"
    t.date "date_of_birth"
    t.string "radio_number", limit: 30
    t.string "crew_number", limit: 30
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role", default: 0, null: false
    t.bigint "team_id"
    t.date "start_date", default: -> { "CURRENT_DATE" }
    t.string "reset_code_digest"
    t.datetime "reset_code_expires_at"
    t.boolean "must_change_password", default: false, null: false
    t.datetime "password_chosen_at"
    t.boolean "profile_pending", default: false, null: false
    t.date "left_on"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["team_id"], name: "index_users_on_team_id"
    t.check_constraint "left_on IS NOT NULL OR email IS NOT NULL AND start_date IS NOT NULL", name: "crew_has_email_and_start_date"
  end

  create_table "vehicles", force: :cascade do |t|
    t.string "name", limit: 50, null: false
    t.string "vehicle_type", limit: 50
    t.string "plate", limit: 20
    t.string "callsign", limit: 30
    t.integer "seats", default: 6, null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_vehicles_on_lower_name", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "drill_attendances", "drills", on_delete: :cascade
  add_foreign_key "drill_attendances", "users", on_delete: :cascade
  add_foreign_key "drills", "users", column: "leader_id"
  add_foreign_key "incident_participations", "incidents"
  add_foreign_key "incident_participations", "teams", on_delete: :nullify
  add_foreign_key "incident_participations", "users"
  add_foreign_key "incident_participations", "vehicles"
  add_foreign_key "incident_swaps", "incidents", on_delete: :cascade
  add_foreign_key "incident_swaps", "users", column: "in_user_id", on_delete: :nullify
  add_foreign_key "incident_swaps", "users", column: "out_user_id", on_delete: :cascade
  add_foreign_key "sessions", "users"
  add_foreign_key "time_entries", "users", column: "created_by_id", on_delete: :nullify
  add_foreign_key "time_entry_participants", "time_entries", on_delete: :cascade
  add_foreign_key "time_entry_participants", "users", on_delete: :cascade
  add_foreign_key "users", "teams"
end
