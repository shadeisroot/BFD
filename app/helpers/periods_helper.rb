# Words for the pages that show a period with Måned / År (/ Alle tider) and ‹ ›: the scoreboard and Udrykningskort.
module PeriodsHelper
  MONTH_NAMES = %w[januar februar marts april maj juni juli august september oktober november december].freeze

  # "november 2026", "2026" or "alle tider". mode is "maaned", "aar" or "alle".
  def period_label(mode, year, month)
    case mode
    when "maaned" then "#{MONTH_NAMES[month - 1]} #{year}"
    when "aar"    then year.to_s
    else "alle tider"
    end
  end

  # "1 udrykning" / "2 udrykninger"
  def count_label(number, one, many)
    "#{number} #{number == 1 ? one : many}"
  end
end
