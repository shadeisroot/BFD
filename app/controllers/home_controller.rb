# The Forside: the image slider, drills you must pick a new date for, a greeting with your own numbers, the newest call-outs, mærkedage, the next drills
# and your team.
class HomeController < ApplicationController
  LATEST_CALLOUTS = 8

  def index
    me = Current.user
    month = Time.current.all_month

    @slides = Slide.ordered.with_attached_image.limit(Slide::MAX)

    # Your call-outs and hours this month, and how many call-outs the station has had.
    month_incidents = Incident.where(occurred_at: month)
    mine = IncidentParticipation.joins(:incident).where(user: me).merge(month_incidents)
    @month_callouts = mine.count
    @month_hours = mine.pick(IncidentParticipation.hours_sum).to_i
    @station_month = month_incidents.count

    # Your place on this year's scoreboard (admins aren't on it).
    @board = Scoreboard.new(Time.current.all_year)
    @my_score = @board.place_of(me)

    # The 8 newest call-outs, and what you did on each (nil = you weren't there). 8 makes the card about as tall as the
    # column beside it (Mærkedage, Næste øvelser, Mit hold).
    @latest = Incident.order(occurred_at: :desc, id: :desc).limit(LATEST_CALLOUTS).includes(:incident_participations)
    @my_parts = IncidentParticipation.where(user: me, incident: @latest).index_by(&:incident_id)

    @marked_days = MarkedDays.new
    @drills = Drill.upcoming.limit(3)
    # Drills a team leader marked you "Kom ikke" on: you get no hours for them until you pick a new date.
    @missed_drills = DrillAttendance.no_show.where(user: me).includes(:drill).map(&:drill)
    @team = me.team
    @team_members = @team ? @team.users.with_attached_avatar.order(:name).to_a : []
  end
end
