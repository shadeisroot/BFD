class CreateDrills < ActiveRecord::Migration[8.1]
  def change
    create_table :drills do |t|
      t.string :title, null: false, limit: 100
      t.text :description, limit: 2000
      t.datetime :held_at

      t.timestamps
    end
  end
end
