class ScoreboardController < ApplicationController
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

    # The call-outs in the period (all of them for "alle tider").
    incidents = Incident.all
    incidents = incidents.where(occurred_at: @range) if @range
    @incident_count = incidents.count

    # One query: per person, the number of call-outs and the sum of hours.
    # Every role counts as a call-out, also Ej indsat. Ej indsat always gets 2 hours, the others the compensation
    # (the same rule as IncidentParticipation#hours).
    # Gives e.g. [[2, 2, 7], [9, 1, 4]] = [user_id, call-outs, hours]
    not_deployed = IncidentParticipation.roles[:not_deployed]
    hours = "SUM(CASE WHEN incident_participations.role = #{not_deployed} " \
            "THEN #{IncidentParticipation::NOT_DEPLOYED_HOURS} ELSE incidents.compensation END)"
    counts = IncidentParticipation.joins(:incident).merge(incidents)
                                  .group(:user_id)
                                  .pluck(:user_id, Arel.sql("COUNT(*)"), Arel.sql(hours))
    totals = counts.to_h { |user_id, n, hours| [ user_id, { incidents: n, hours: hours.to_i } ] }

    # Everyone gets a line, also the people with 0. Administrators are left out of the scoreboard.
    @scores = User.where.not(role: :admin).order(:name).map do |user|
      score = totals.fetch(user.id, { incidents: 0, hours: 0 })
      { user: user, incidents: score[:incidents], hours: score[:hours] }
    end

    # Rank by "udrykninger" (default) or "timer". The other number breaks ties.
    @sort = params[:sorter] == "timer" ? "timer" : "udrykninger"
    @first, @second = @sort == "timer" ? %i[hours incidents] : %i[incidents hours]

    # Only people with at least one call-out are ranked, highest first, then by name.
    @ranked = @scores.select { |s| s[:incidents].positive? }
                     .sort_by { |s| [ -s[@first], -s[@second], s[:user].name ] }

    # Same score as the one above = same place: 1, 2, 2, 4
    @ranked.each_with_index do |s, i|
      above = @ranked[i - 1] if i.positive?
      tie = above && above[@first] == s[@first] && above[@second] == s[@second]
      s[:place] = tie ? above[:place] : i + 1
    end

    # The people with 0, shown in one line under the list.
    @zero = @scores.select { |s| s[:incidents].zero? }

    # The logged-in person's own line, and the person just above them (for "X efter ...").
    @mine = @ranked.find { |s| s[:user] == Current.user }
    @above_me = @ranked.reverse.find { |s| s[:place] < @mine[:place] } if @mine

    # Teams: the sum for everyone on each team, best first.
    @teams = @scores.select { |s| s[:user].team_number.present? }
                    .group_by { |s| s[:user].team_number }
                    .map { |team, rows| { team: team, size: rows.size, incidents: rows.sum { |s| s[:incidents] }, hours: rows.sum { |s| s[:hours] } } }
                    .sort_by { |t| [ -t[@first], -t[@second], t[:team].to_i ] }

    # Where the ‹ › arrows go. nil = no arrow (before the first call-out, or after this month).
    set_arrows(today)
  end

  private
    def set_arrows(today)
      first_day = Incident.minimum(:occurred_at)&.to_date || today

      case @mode
      when "maaned"
        current = Date.new(@year, @month, 1)
        prev_month = current.prev_month
        next_month = current.next_month
        @prev = { aar: prev_month.year, maaned: prev_month.month } if prev_month >= first_day.beginning_of_month
        @next = { aar: next_month.year, maaned: next_month.month } if next_month <= today.beginning_of_month
      when "aar"
        @prev = { aar: @year - 1 } if @year - 1 >= first_day.year
        @next = { aar: @year + 1 } if @year + 1 <= today.year
      end
    end
end
