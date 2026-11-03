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

ActiveRecord::Schema[8.1].define(version: 2026_11_03_114811) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "incidents", force: :cascade do |t|
    t.string "incident_number"
    t.datetime "occurred_at"
    t.string "incident_description"
    t.string "address"
    t.integer "compensation"
    t.string "vejle_incident_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["incident_number"], name: "index_incidents_on_incident_number", unique: true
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
    t.index ["email"], name: "index_users_on_email", unique: true
  end
end
