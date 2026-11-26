class NormalizeUserPhones < ActiveRecord::Migration[8.1]
  def up
    User.reset_column_information

    User.find_each do |user|
      next if user.phone.blank?

      parsed = Phonelib.parse(user.phone, "DK")
      user.update_column(:phone, parsed.e164) if parsed.possible?
    end
  end

  def down
  end
end
