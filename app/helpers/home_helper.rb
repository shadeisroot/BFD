# Words for the Forside.
module HomeHelper
  # The outline icons on the Forside (24×24, drawn with a 1.8 stroke).
  ICON_PATHS = {
    cake: "M12 8.25v-1.5m0 1.5c-1.36 0-2.7.06-4.03.18A2.02 2.02 0 0 0 6 10.45v2.89m6-5.09c1.36 0 2.7.06 4.03.18A2.02 2.02 0 0 1 18 10.45v2.89M3 16.5v4.5h18v-4.5m-18 0c1.5 0 1.5-1.5 3-1.5s1.5 1.5 3 1.5 1.5-1.5 3-1.5 1.5 1.5 3 1.5 1.5-1.5 3-1.5 1.5 1.5 3 1.5M12 4.5a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Z",
    medal: "M16.5 18.75h-9m9 0a3 3 0 0 1 3 3h-15a3 3 0 0 1 3-3m9 0v-3.38c0-.62-.5-1.12-1.13-1.12h-.87a6.02 6.02 0 0 1-2.48-.55m3.48-8.95c.98.14 1.95.32 2.9.53a6 6 0 0 1-3.5 5.35m.6-5.88V4.27M7.5 4.27c-.98.14-1.95.32-2.9.53a6 6 0 0 0 3.5 5.35m-.6-5.88V2.72A48.2 48.2 0 0 1 12 2.25c1.53 0 3.04.08 4.5.22v1.8M7.5 4.27a48.2 48.2 0 0 1 9 0m-4.5 9.98a6 6 0 0 1-2.48-.55",
    callouts: "M15.36 5.21A8.25 8.25 0 0 1 12 21 8.25 8.25 0 0 1 6.04 7.04 8.29 8.29 0 0 0 9 9.6a8.98 8.98 0 0 1 3.36-6.87 8.25 8.25 0 0 0 3 2.48Z M12 18a3.75 3.75 0 0 0 .5-7.47 6 6 0 0 0-2.33 4.17A3 3 0 0 1 8.69 12.5 3.75 3.75 0 0 0 12 18Z",
    hours: "M12 6v6h4.5m4.5 0a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z",
    place: "M16.5 18.75h-9m9 0a3 3 0 0 1 3 3h-15a3 3 0 0 1 3-3m9 0v-3.38c0-.62-.5-1.12-1.13-1.12h-.87m-9.75 0h-.87c-.62 0-1.13.5-1.13 1.12v3.38m11.75-4.5a6 6 0 0 0 3-5.2V3.75h-15v5.8a6 6 0 0 0 3 5.2m9 0a6 6 0 0 1-9 0"
  }.freeze

  DAY_NAMES = %w[søndag mandag tirsdag onsdag torsdag fredag lørdag].freeze

  # "Godmorgen" before 10, "Goddag" until 17, then "Godaften" (one word, as Danish writes a greeting).
  def greeting(time = Time.current)
    if time.hour < 10 then "Godmorgen"
    elsif time.hour < 17 then "Goddag"
    else "Godaften"
    end
  end

  # "søndag 29. november 2026"
  def long_danish_date(date)
    "#{DAY_NAMES[date.wday]} #{date.day}. #{PeriodsHelper::MONTH_NAMES[date.month - 1]} #{date.year}"
  end

  # When a mærkedag is: "I morgen" or "14. december". Today's are shown as big cards instead.
  def marked_day_when(day)
    day.days == 1 ? "I morgen" : "#{day.date.day}. #{PeriodsHelper::MONTH_NAMES[day.date.month - 1]}"
  end

  # An icon from ICON_PATHS, e.g. home_icon(:cake, "h-4 w-4").
  def home_icon(name, css)
    tag.svg(tag.path(d: ICON_PATHS.fetch(name)), class: css, viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
            "stroke-width": "1.8", "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": "true")
  end
end
