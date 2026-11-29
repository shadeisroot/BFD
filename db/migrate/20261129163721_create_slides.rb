# The images in the slider at the top of the Forside. Admin uploads them on the Forside-billeder page.
# Each slide has an image (Active Storage), a title and a short text, and a position (1 is shown first).
class CreateSlides < ActiveRecord::Migration[8.1]
  def change
    create_table :slides do |t|
      t.string :title, null: false, limit: 60
      t.string :text, limit: 150
      t.integer :position, null: false, default: 1
      t.timestamps
    end
  end
end
