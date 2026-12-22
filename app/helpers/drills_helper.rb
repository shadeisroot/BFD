module DrillsHelper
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

  # "18:30–21:00", or just "18:30" when there is no end time.
  def drill_time_span(drill)
    [ drill.held_at, drill.ends_at ].compact.map { |t| t.strftime("%H:%M") }.join("–")
  end
end
