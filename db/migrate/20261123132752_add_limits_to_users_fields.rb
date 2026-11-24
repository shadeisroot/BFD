class AddLimitsToUsersFields < ActiveRecord::Migration[8.1]
  def up
    change_column :users, :address, :string, limit: 100
    change_column :users, :phone, :string, limit: 30
    change_column :users, :radio_number, :string, limit: 30
    change_column :users, :team_number, :string, limit: 30
    change_column :users, :crew_number, :string, limit: 30
  end

  def down
    change_column :users, :address, :string
    change_column :users, :phone, :string
    change_column :users, :radio_number, :string
    change_column :users, :team_number, :string
    change_column :users, :crew_number, :string
  end
end
