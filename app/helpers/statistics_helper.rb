# Words, numbers and the chart for the Statistik page (see Statistics).
module StatisticsHelper
  WEEKDAYS = DanishDatesHelper::DAY_NAMES.rotate(1).map(&:capitalize).freeze # Monday first
  # The heatmap: more call-outs = a darker red. The first is for 0.
  HEAT_COLORS = %w[bg-slate-50 bg-red-50 bg-red-100 bg-red-200 bg-red-300 bg-red-400 bg-red-600].freeze
  # The step between the lines in a chart, for numbers up to 40, 100 … Above that it is 1000.
  CHART_STEPS = { 40 => 5, 100 => 10, 400 => 50, 1000 => 100, 4000 => 500 }.freeze
  # How many categories are shown before "Vis alle".
  CATEGORIES_SHOWN = 10

  # 2270 => "2.270", 5.0 => "5,0"
  def stat_number(value)
    value.is_a?(Float) ? format("%.1f", value).tr(".", ",") : number_with_delimiter(value, delimiter: ".")
  end

  # "kl. 06–09" for slot 2.
  def slot_label(slot)
    from = slot * Statistics::SLOT_HOURS
    format("kl. %02d–%02d", from, (from + Statistics::SLOT_HOURS) % 24)
  end

  def category_name(id)
    id ? incident_category_label(id) : "Uden kategori"
  end

  # How dark a heatmap square is: 0 call-outs is grey, the busiest square is the darkest red.
  # With min, the squares with that number get the lightest red, so close numbers are easier to tell apart.
  def heat_color(value, max, min: 1)
    return HEAT_COLORS.first if value.zero? || max.zero?

    darkest = HEAT_COLORS.size - 1
    HEAT_COLORS[((value - min + 1) * darkest.to_f / (max - min + 1)).ceil.clamp(1, darkest)]
  end

  # The comparison under a number: "▼ -12%" and "mod 172 i samme periode 2025".
  # Returns nil when the year before has no call-outs.
  def stat_change(now, before)
    change = Statistics.change(now, before)
    "#{signed_change(change)}%" if change
  end

  # "▲ +3", "▼ -2" or "■ 0"
  def signed_change(change)
    arrow = change.positive? ? "▲" : change.negative? ? "▼" : "■"
    "#{arrow} #{"+" if change.positive?}#{change}"
  end

  # "2026 (indtil nu)", "176 udrykninger" and "3.152 mandetimer", a line each.
  def year_summary(stats)
    [ "#{stats.year}#{" (indtil nu)" unless stats.finished?}",
      count_label(stats.count, "udrykning", "udrykninger"),
      "#{stat_number(stats.hours)} mandetimer" ].join("\n")
  end

  # A choice in the round white menus at the top ("Ét år", "5 år"). The current one is red.
  def stat_pill(label, path, current:)
    link_to label, path, class: "rounded-full px-3.5 py-2 font-semibold #{current ? "bg-red-600 text-white" : "text-slate-600 hover:bg-slate-100"}",
                         aria: { current: ("page" if current) }
  end

  # The y-axis of a chart: a round top and the step between the lines, e.g. [20, 5].
  def chart_scale(max)
    step = CHART_STEPS.find { |up_to, _| max <= up_to }&.last || 1000
    [ [ (max.to_f / step).ceil * step, step ].max, step ]
  end
end
