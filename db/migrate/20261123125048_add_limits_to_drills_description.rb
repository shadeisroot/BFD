class AddLimitsToDrillsDescription < ActiveRecord::Migration[8.1]
  def up
    change_column :drills, :description, :string, limit: 280
  end

  def down
    change_column :drills, :description, :string
  end
end
