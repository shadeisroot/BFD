# Andre timer: hours that don't come from a call-out (a meeting, a course, maintenance …).
# A team leader or admin adds one entry for one day, with the people who were there and each one's hours.
class CreateTimeEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :time_entries do |t|
      t.string :kind, null: false
      t.date :occurred_on, null: false
      t.string :description, null: false
      # Who added it. Kept if that person is deleted later.
      t.references :created_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.timestamps
    end
    add_index :time_entries, :occurred_on

    create_table :time_entry_participants do |t|
      t.references :time_entry, null: false, foreign_key: { on_delete: :cascade }
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      # Half hours are allowed: 1.5
      t.decimal :hours, precision: 4, scale: 1, null: false
      t.timestamps
    end
    add_index :time_entry_participants, %i[ time_entry_id user_id ], unique: true
  end
end
