# Words, numbers and the chart for the Statistik page (see Statistics).
module StatisticsHelper
  WEEKDAYS = %w[Mandag Tirsdag Onsdag Torsdag Fredag Lørdag Søndag].freeze
  # The heatmap: more call-outs = a darker red. The first is for 0.
  HEAT_COLORS = %w[bg-slate-50 bg-red-50 bg-red-100 bg-red-200 bg-red-300 bg-red-400 bg-red-600].freeze

  # 2270 => "2.270", 5.0 => "5,0"
  def stat_number(value)
    value.is_a?(Float) ? format("%.1f", value).tr(".", ",") : number_with_delimiter(value, delimiter: ".")
  end

  # "kl. 06–09" for slot 2.
  def slot_label(slot)
    from = slot * Statistics::SLOT_HOURS
    format("kl. %02d–%02d", from, (from + Statistics::SLOT_HOURS) % 24)
  end

  # "22. juni"
  def day_label(date)
    "#{date.day}. #{PeriodsHelper::MONTH_NAMES[date.month - 1]}"
  end

  # How dark a heatmap square is: 0 call-outs is grey, the busiest square is the darkest red.
  def heat_color(value, max)
    return HEAT_COLORS.first if value.zero? || max.zero?

    HEAT_COLORS[[ (value * (HEAT_COLORS.size - 1).to_f / max).ceil, HEAT_COLORS.size - 1 ].min]
  end

  # The comparison under a number: "▼ -12%" and "mod 172 i samme periode 2025".
  # Returns nil when the year before has no call-outs.
  def stat_change(now, before)
    change = Statistics.change(now, before)
    return if change.nil?

    arrow = change.positive? ? "▲" : change.negative? ? "▼" : "■"
    "#{arrow} #{"+" if change.positive?}#{change}%"
  end

  # The y-axis of the chart: a round top and the step between the lines, e.g. [20, 5].
  def chart_scale(max)
    step = max > 100 ? 50 : max > 40 ? 10 : 5
    [ [ (max.to_f / step).ceil * step, step ].max, step ]
  end
end
