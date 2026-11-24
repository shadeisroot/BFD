module IncidentMapsHelper
  # A link to Udrykningskort that keeps the current period and Alle/Mine, and changes what you pass in.
  # E.g. incident_map_link_params(vis: "mine") or incident_map_link_params(periode: "aar").
  def incident_map_link_params(changes = {})
    current = { periode: (@mode if @mode == "aar"), aar: @year, maaned: (@month if @mode == "maaned"), vis: ("mine" if @mine) }
    current.merge(changes).compact
  end

  # Everything the map's JavaScript needs about the pins: one array per place, newest call-out first.
  def incident_map_places_json(places, my_roles)
    recent_since = IncidentMapsController::RECENT.ago

    places.map do |place|
      place.map do |incident|
        leader = incident.incident_participations.find(&:leader?)
        { id: incident.id,
          number: incident.incident_number,
          lat: incident.latitude.to_f,
          lng: incident.longitude.to_f,
          date: incident.occurred_at&.strftime("%d-%m-%Y"),
          time: incident.occurred_at&.strftime("%H:%M"),
          description: incident.incident_description,
          address: incident.address,
          leader: leader&.user&.name,
          crew: incident.incident_participations.size,
          my_role: my_roles[incident.id],
          recent: incident.occurred_at.present? && incident.occurred_at >= recent_since,
          url: incident_path(incident) }
      end
    end.to_json
  end
end
