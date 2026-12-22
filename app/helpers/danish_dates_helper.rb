# Dates in Danish. Rails writes months and days in English, so all pages take the names from here.
module DanishDatesHelper
  MONTH_NAMES = %w[januar februar marts april maj juni juli august september oktober november december].freeze
  DAY_NAMES = %w[søndag mandag tirsdag onsdag torsdag fredag lørdag].freeze # wday 0 is Sunday

  # "nov"
  def short_month(date)
    MONTH_NAMES[date.month - 1].first(3)
  end

  # "21. januar"
  def day_and_month(date)
    "#{date.day}. #{MONTH_NAMES[date.month - 1]}"
  end

  # "4. november 2026"
  def full_date(date)
    "#{day_and_month(date)} #{date.year}"
  end

  # "torsdag 21. januar"
  def weekday_and_date(date)
    "#{DAY_NAMES[date.wday]} #{day_and_month(date)}"
  end

  # "søndag 29. november 2026"
  def weekday_and_full_date(date)
    "#{DAY_NAMES[date.wday]} #{full_date(date)}"
  end
end
