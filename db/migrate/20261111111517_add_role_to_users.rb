class AddRoleToUsers < ActiveRecord::Migration[8.1]
  def change
    # 0 = member, 1 = team leader, 2 = admin. The names live in the User model.
    # Everyone starts as a member, including the users that already exist.
    add_column :users, :role, :integer, default: 0, null: false
  end
end
