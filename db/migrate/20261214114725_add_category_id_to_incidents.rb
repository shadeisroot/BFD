class AddCategoryIdToIncidents < ActiveRecord::Migration[8.1]
  def change
    add_column :incidents, :category_id, :integer
    add_index :incidents, :category_id
  end
end
