class ScoreboardController < ApplicationController
  include PeriodNavigation

  def index
    # Which kind of period: "maaned" (month), "aar" (year) or "alle" (all time).
    # Opening the page without anything in the URL (e.g. from the sidebar) shows this year.
    # Anything else in the URL also falls back to year.
    @mode = %w[maaned aar alle].include?(params[:periode]) ? params[:periode] : "aar"

    # Which year and month. Without them in the URL we use today.
    today = Date.current
    @year  = (params[:aar].presence || today.year).to_i
    @month = (params[:maaned].presence || today.month).to_i.clamp(1, 12)

    # The dates to count call-outs between. nil means "no limit" (all time).
    @range =
      case @mode
      when "maaned" then Time.zone.local(@year, @month).all_month
      when "aar"    then Time.zone.local(@year).all_year
      end

    # Per person the call-outs and hours in the period, ranked (see Scoreboard).
    # Rank by "udrykninger" (default) or "timer". The other number breaks ties.
    board = Scoreboard.new(@range, sort: params[:sorter])
    @sort, @first, @second = board.sort, board.first, board.second
    @incident_count = board.incident_count
    @scores = board.scores
    @ranked = board.ranked
    # The people with 0, shown in one line under the list.
    @zero = board.zero

    # The logged-in person's own line, and the person just above them (for "X efter ...").
    @mine = board.place_of(Current.user)
    @above_me = @ranked.reverse.find { |s| s[:place] < @mine[:place] } if @mine

    # Teams: the sum for everyone on each team, best first.
    # Ties keep the teams' usual order (Team.ordered).
    team_order = Team.ordered.ids
    @teams = @scores.select { |s| s[:user].team }
                    .group_by { |s| s[:user].team }
                    .map { |team, rows| { team: team, size: rows.size, incidents: rows.sum { |s| s[:incidents] }, hours: rows.sum { |s| s[:hours] } } }
                    .sort_by { |t| [ -t[@first], -t[@second], team_order.index(t[:team].id) ] }

    # Where the ‹ › arrows go. nil = no arrow (before the first call-out, or after this month).
    set_period_arrows(today)
  end
end
