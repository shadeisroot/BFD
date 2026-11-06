class AddCompensationCheckToIncidents < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :incidents, "compensation >= 0", name: "compensation_non_negative"
  end
end
