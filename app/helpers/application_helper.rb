module ApplicationHelper
  def display_phone(phone)
  return "—" if phone.blank?

  parsed = Phonelib.parse(phone)
  parsed.possible? ? parsed.international : phone
  end
end
