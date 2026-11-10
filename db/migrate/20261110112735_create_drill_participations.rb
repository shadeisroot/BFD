class CreateDrillParticipations < ActiveRecord::Migration[8.1]
  def change
    create_table :drill_participations do |t|
      t.references :drill, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
