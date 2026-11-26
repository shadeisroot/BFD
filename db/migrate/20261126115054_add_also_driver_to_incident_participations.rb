# In rare cases the team leader on a call-out was also the designated driver.
# The team leader keeps the role "leader" (one per call-out) and this says they drove too.
# Only used on the leader's row; everyone else's is always false. Old call-outs all start as false.
class AddAlsoDriverToIncidentParticipations < ActiveRecord::Migration[8.1]
  def change
    add_column :incident_participations, :also_driver, :boolean, default: false, null: false
  end
end
