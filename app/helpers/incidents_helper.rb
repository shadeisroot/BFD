module IncidentsHelper
  MAX_SHOWN = 3

  def participants_line(incident, term)
    users = incident.users.sort_by(&:name)
    return if users.empty?

    term = term.to_s.strip.downcase
    matched, others = term.present? ? users.partition { |u| u.name.downcase.include?(term) } : [ [], users ]

    shown = (matched + others).first(MAX_SHOWN)
    rest = users.size - shown.size

    name = shown.map do |user|
      matched.include?(user) ? tag.span(user.name, class: "font-semibold text-red-700") : user.name
    end

    tag.span(
      safe_join([ safe_join(name, ", "), (" +#{rest}" if rest > 0) ]),
      title: users.map(&:name).join(", ")
    )
  end
end
