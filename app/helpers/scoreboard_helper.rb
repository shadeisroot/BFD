module ScoreboardHelper
  MONTH_NAMES = %w[januar februar marts april maj juni juli august september oktober november december].freeze

  # "november 2026", "2026" or "alle tider"
  def scoreboard_period_label(mode, year, month)
    case mode
    when "maaned" then "#{MONTH_NAMES[month - 1]} #{year}"
    when "aar"    then year.to_s
    else "alle tider"
    end
  end

  # A link to the scoreboard that keeps the current period and sort, and changes what you pass in.
  # E.g. scoreboard_link_params(sorter: "timer") or scoreboard_link_params(periode: "aar").
  def scoreboard_link_params(changes = {})
    current = { periode: @mode, aar: @year, maaned: (@month if @mode == "maaned"), sorter: (@sort if @sort == "timer") }
    current.merge(changes).compact
  end

  # "AB" for "Anne Bach"
  def scoreboard_initials(user)
    user.name.split.values_at(0, -1).uniq.map { |word| word[0] }.join.upcase
  end

  # "1 udrykning" / "2 udrykninger"
  def scoreboard_count(number, one, many)
    "#{number} #{number == 1 ? one : many}"
  end
end
