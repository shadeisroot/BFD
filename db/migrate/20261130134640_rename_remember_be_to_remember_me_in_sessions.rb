class RenameRememberBeToRememberMeInSessions < ActiveRecord::Migration[8.1]
  def change
    rename_column :sessions, :remember_be, :remember_me
  end
end
