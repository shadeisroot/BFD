module DrillsHelper
  DANISH_MONTHS = %w[jan feb mar apr maj jun jul aug sep okt nov dec].freeze
  DANISH_MONTH_NAMES = %w[januar februar marts april maj juni juli august september oktober november december].freeze
  DANISH_DAY_NAMES = %w[Søndag Mandag Tirsdag Onsdag Torsdag Fredag Lørdag].freeze # wday 0 is Sunday

  # Tailwind colors for each drill type label.
  DRILL_TYPE_COLORS = {
    "smoke_diving" => "bg-red-100 text-red-700",
    "extrication" => "bg-sky-100 text-sky-700",
    "first_aid" => "bg-emerald-100 text-emerald-700",
    "water" => "bg-indigo-100 text-indigo-700",
    "team" => "bg-amber-100 text-amber-700"
  }.freeze

  # Team colors, the same as on the users pages.
  TEAM_COLORS = {
    "1" => "bg-red-100 text-red-700",
    "2" => "bg-sky-100 text-sky-700",
    "3" => "bg-emerald-100 text-emerald-700"
  }.freeze

  def drill_type_classes(drill)
    DRILL_TYPE_COLORS.fetch(drill.drill_type, "bg-slate-100 text-slate-600")
  end

  # "nov" for November. Rails prints English month names, so we keep our own list.
  def danish_month(time)
    DANISH_MONTHS[time.month - 1]
  end

  # "Tirsdag 17. november 2026"
  def danish_long_date(time)
    "#{DANISH_DAY_NAMES[time.wday]} #{time.day}. #{DANISH_MONTH_NAMES[time.month - 1]} #{time.year}"
  end

  # "18:30–21:00", or just "18:30" when there is no end time.
  def drill_time_span(drill)
    [ drill.held_at, drill.ends_at ].compact.map { |t| t.strftime("%H:%M") }.join("–")
  end

  def user_initials(user)
    user.name.split.values_at(0, -1).uniq.map { |word| word[0] }.join.upcase
  end

  def team_color_classes(user)
    TEAM_COLORS.fetch(user.team_number.to_s, "bg-slate-100 text-slate-500")
  end
end
