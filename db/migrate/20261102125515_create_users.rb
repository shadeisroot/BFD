class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :username, null: false
      t.string :password_digest, null: false
      t.string :name, null: false
      t.string :address
      t.string :phone
      t.string :email, null: false
      t.date :date_of_birth
      t.string :radio_number
      t.string :team_number
      t.string :crew_number

      t.timestamps
    end
    add_index :users, :username, unique: true
    add_index :users, :email, unique: true
  end
end
