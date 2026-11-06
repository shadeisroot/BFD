class RenameOccuredAtToOccurredAtInIncidents < ActiveRecord::Migration[8.1]
  def change
    rename_column :incidents, :occured_at, :occurred_at
  end
end
