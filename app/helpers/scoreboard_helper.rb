module ScoreboardHelper
  # A link to the scoreboard that keeps the current period and sort, and changes what you pass in.
  # E.g. scoreboard_link_params(sorter: "timer") or scoreboard_link_params(periode: "aar").
  def scoreboard_link_params(changes = {})
    current = { periode: @mode, aar: @year, maaned: (@month if @mode == "maaned"), sorter: (@sort if @sort == "timer") }
    current.merge(changes).compact
  end
end
