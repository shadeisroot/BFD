# Udrykningskort: where the call-outs were, on a map, for a month or a year.
# Everyone logged in can see it. ?vis=mine shows only the call-outs you were on.
class IncidentMapsController < ApplicationController
  # Pins from the last 30 days are red, older ones grey.
  RECENT = 30.days

  def show
    today = Date.current
    # "maaned" (month, the default) or "aar" (year). Without a year and month in the URL we use today.
    @mode = params[:periode] == "aar" ? "aar" : "maaned"
    @year = (params[:aar].presence || today.year).to_i
    @month = (params[:maaned].presence || today.month).to_i.clamp(1, 12)
    @mine = params[:vis] == "mine"

    range = @mode == "aar" ? Time.zone.local(@year).all_year : Time.zone.local(@year, @month).all_month
    incidents = Incident.where(occurred_at: range)
                        .includes(incident_participations: :user)
                        .order(occurred_at: :desc, id: :desc)
    incidents = incidents.where(id: Current.user.incident_participations.select(:incident_id)) if @mine
    @incidents = incidents.to_a

    # Your own role on each call-out in the list, e.g. { 12 => "Holdleder" }
    @my_roles = @incidents.to_h do |incident|
      [ incident.id, incident.incident_participations.find { |p| p.user_id == Current.user.id }&.role_name ]
    end.compact

    # Call-outs at the same place (within about 10 metres) share one pin with the count on it.
    # Newest first within each place.
    @places = @incidents.select(&:pin?).group_by { |i| [ i.latitude.round(4), i.longitude.round(4) ] }.values
    @place_size = @places.flat_map { |place| place.map { |i| [ i.id, place.size ] } }.to_h
    @without_pin = @incidents.size - @place_size.size

    set_arrows(today)
  end

  private
    # Where the ‹ › arrows go. nil = no arrow (before the first call-out, or after this month).
    def set_arrows(today)
      first_day = Incident.minimum(:occurred_at)&.to_date || today

      if @mode == "maaned"
        current = Date.new(@year, @month, 1)
        @prev = { aar: current.prev_month.year, maaned: current.prev_month.month } if current.prev_month >= first_day.beginning_of_month
        @next = { aar: current.next_month.year, maaned: current.next_month.month } if current.next_month <= today.beginning_of_month
      else
        @prev = { aar: @year - 1 } if @year - 1 >= first_day.year
        @next = { aar: @year + 1 } if @year + 1 <= today.year
      end
    end
end
