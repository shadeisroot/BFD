# Passwords without email: admin gives a one-time code, both to new users (first login) and when resetting a
# password. The person logs in with it and must choose a new password before anything else.
# - reset_code_digest: the code, hashed like a password (the code itself is never stored)
# - reset_code_expires_at: when the code stops working
# - must_change_password: true from when the code is given until the person has chosen a password
# - password_chosen_at: when the person last chose their own password. Empty for a new user who hasn't logged in
#   yet, which is how Mandskab tells "har ikke logget ind endnu" apart from a reset. Existing users have chosen one.
# - profile_pending: a new user, made by admin with only name, email, start date and role, must fill in their
#   own address, birthday and mobile (Dine oplysninger) at their first login. Existing users are not asked.
class AddPasswordResetCodeToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :reset_code_digest, :string
    add_column :users, :reset_code_expires_at, :datetime
    add_column :users, :must_change_password, :boolean, null: false, default: false
    add_column :users, :password_chosen_at, :datetime
    add_column :users, :profile_pending, :boolean, null: false, default: false
    execute "UPDATE users SET password_chosen_at = created_at"
  end

  def down
    remove_column :users, :profile_pending
    remove_column :users, :password_chosen_at
    remove_column :users, :must_change_password
    remove_column :users, :reset_code_expires_at
    remove_column :users, :reset_code_digest
  end
end
