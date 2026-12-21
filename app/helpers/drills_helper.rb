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

  def drill_type_classes(drill)
    DRILL_TYPE_COLORS.fetch(drill.drill_type, "bg-slate-100 text-slate-600")
  end

  # "nov" for November. Rails prints English month names, so we keep our own list.
  # "2½ timer", "1 time", "45 min": a drill's length, rounded down to the half hour.
  def drill_hours_text(hours)
    return "#{(hours * 60).round} min" if hours.positive? && hours < 1

    whole = hours.floor
    half = hours - whole >= 0.5
    "#{whole}#{"½" if half} #{whole == 1 && !half ? "time" : "timer"}"
  end

  # "i dag", "i morgen" or "om 3 dage" for a drill that hasn't happened yet.
  def drill_countdown(drill)
    days = (drill.held_at.to_date - Date.current).to_i
    case days
    when 0 then "i dag"
    when 1 then "i morgen"
    else "om #{days} dage"
    end
  end

  def danish_month(time)
    DANISH_MONTHS[time.month - 1]
  end

  # "Tirsdag 17. november 2026"
  def danish_long_date(time)
    "#{DANISH_DAY_NAMES[time.wday]} #{time.day}. #{DANISH_MONTH_NAMES[time.month - 1]} #{time.year}"
  end

  # "torsdag 21. januar", for someone's own date in a sentence.
  def drill_day(time)
    "#{DANISH_DAY_NAMES[time.wday].downcase} #{day_and_month(time)}"
  end

  # "21. januar"
  def day_and_month(time)
    "#{time.day}. #{DANISH_MONTH_NAMES[time.month - 1]}"
  end

  # "18:30–21:00", or just "18:30" when there is no end time.
  def drill_time_span(drill)
    [ drill.held_at, drill.ends_at ].compact.map { |t| t.strftime("%H:%M") }.join("–")
  end
end
