# The scoreboard for a period: per person the number of call-outs and the hours, and who is in which place.
# Used by the Scoretavle page and by the Forside ("Din placering").
#
#   board = Scoreboard.new(Time.current.all_year)            # nil = all time
#   board.ranked.first  # => { user: <User>, incidents: 12, hours: 40, place: 1 }
#   board.place_of(Current.user)  # => the person's line, or nil when they have no call-outs
class Scoreboard
  # sort: "udrykninger" (call-outs first, the default) or "timer" (hours first). The other number breaks ties.
  attr_reader :range, :sort, :first, :second

  def initialize(range, sort: "udrykninger")
    @range = range
    @sort = sort == "timer" ? "timer" : "udrykninger"
    @first, @second = @sort == "timer" ? %i[hours incidents] : %i[incidents hours]
  end

  # The call-outs in the period (all of them when range is nil).
  def incidents
    @incidents ||= range ? Incident.where(occurred_at: range) : Incident.all
  end

  def incident_count
    @incident_count ||= incidents.count
  end

  # Everyone gets a line, also the people with 0. Administrators are left out of the scoreboard.
  # Every role counts as a call-out, also Ej indsat. Ej indsat always gets 2 hours, the others the compensation
  # (IncidentParticipation.hours_sum, the same rule as IncidentParticipation#hours).
  def scores
    @scores ||= begin
      # One query, e.g. [[2, 2, 7], [9, 1, 4]] = [user_id, call-outs, hours]
      counts = IncidentParticipation.joins(:incident).merge(incidents)
                                    .group(:user_id)
                                    .pluck(:user_id, Arel.sql("COUNT(*)"), IncidentParticipation.hours_sum)
      totals = counts.to_h { |user_id, n, hours| [ user_id, { incidents: n, hours: hours.to_i } ] }

      User.where.not(role: :admin).includes(:team, avatar_attachment: :blob).order(:name).map do |user|
        { user: user, **totals.fetch(user.id, { incidents: 0, hours: 0 }) }
      end
    end
  end

  # The teams with their members now (size) and the call-outs and hours they had in the period, by the team people
  # were on at the time of each call-out: [{ team:, size:, incidents:, hours: }] in the teams' usual order.
  # Teams with nobody on them and nothing in the period are left out.
  def teams
    @teams ||= begin
      totals = IncidentParticipation.joins(:incident).merge(incidents).where.not(team_id: nil)
                                    .group(:team_id)
                                    .pluck(:team_id, Arel.sql("COUNT(*)"), IncidentParticipation.hours_sum)
                                    .to_h { |team_id, n, hours| [ team_id, { incidents: n, hours: hours.to_i } ] }
      sizes = User.where.not(role: :admin).where.not(team_id: nil).group(:team_id).count
      Team.ordered.filter_map do |team|
        next unless sizes.key?(team.id) || totals.key?(team.id)

        { team: team, size: sizes.fetch(team.id, 0), **totals.fetch(team.id, { incidents: 0, hours: 0 }) }
      end
    end
  end

  # Only people with at least one call-out are ranked, highest first, then by name.
  # Same score as the one above = same place: 1, 2, 2, 4
  def ranked
    @ranked ||= begin
      rows = scores.select { |s| s[:incidents].positive? }
                   .sort_by { |s| [ -s[first], -s[second], s[:user].name ] }
      rows.each_with_index do |s, i|
        above = rows[i - 1] if i.positive?
        tie = above && above[first] == s[first] && above[second] == s[second]
        s[:place] = tie ? above[:place] : i + 1
      end
    end
  end

  # The people with 0 call-outs.
  def zero
    scores.select { |s| s[:incidents].zero? }
  end

  # The person's line in the ranking, or nil when they aren't ranked.
  def place_of(user)
    ranked.find { |s| s[:user] == user }
  end
end
