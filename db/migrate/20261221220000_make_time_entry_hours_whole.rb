# Andre timer are paid in whole hours, like call-outs: half hours already saved are rounded up.
class MakeTimeEntryHoursWhole < ActiveRecord::Migration[8.1]
  def up
    change_column :time_entry_participants, :hours, :integer, null: false, using: "CEIL(hours)::integer"
  end

  def down
    change_column :time_entry_participants, :hours, :decimal, precision: 4, scale: 1, null: false
  end
end
