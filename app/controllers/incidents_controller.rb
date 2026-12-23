class IncidentsController < ApplicationController
  # What on the form is about the crew, and goes to Incident#assign_crew instead of straight onto the call-out.
  CREW_PARAMS = %i[ crew leader_id vehicles seats swaps seats_after ].freeze

  # Everyone can see incidents. Only team leaders and admins can create, edit and delete them.
  before_action :require_leader_or_admin, except: %i[ index show ]

  def index
    @q = Incident.ransack(params[:q])
    # Newest year first, and the highest number first within each year. Clicking "Nr" flips the numbers
    # within each year; the years stay newest first (see Incident.sort_by_number_desc / _asc).
    @q.sorts = "number desc" if @q.sorts.empty?
    sort = @q.sorts.first.name == "number" && @q.sorts.first.dir == "asc" ? :sort_by_number_asc : :sort_by_number_desc

    # Searching for a person's name joins the crew, which would list a call-out once per person on it.
    # So the search only picks out which call-outs match, and the list shows each of them once, in the order above.
    matching = @q.result.reorder(nil).select(:id)
    # "Mine udrykninger" (?vis=mine): only the call-outs you were on. The search, dates and sorting still apply.
    @mine = params[:vis] == "mine"
    matching = matching.where(id: Current.user.incident_participations.select(:incident_id)) if @mine
    @my_count = Current.user.incident_participations.count
    @incidents = Incident.where(id: matching).public_send(sort).preload(incident_participations: { user: [ :team, { avatar_attachment: :blob } ] })

    # How many call-outs each month has in this search, for the month headings, e.g. { [2026, 11] => 5 }.
    # Counted over the whole search, so a month split across two pages still shows its full number.
    @month_counts = Incident.where(id: matching)
                            .group(Arel.sql(Incident::YEAR_SQL), Arel.sql(Incident::MONTH_SQL))
                            .count
                            .transform_keys { |year, month| [ year.to_i, month.to_i ] }

    # 25 at a time. ?page=2 in the URL gives the next 25. Search and sort above are kept,
    # because Pagy keeps the rest of the URL (?q[...]) in its page links.
    @pagy, @incidents = pagy(:offset, @incidents, limit: 25)
  end

  def show
    person = [ :team, { avatar_attachment: :blob } ]
    @incident = Incident.includes(incident_participations: [ :vehicle, { user: person } ], swaps: { out_user: person, in_user: person })
                        .find(params[:id])
  end

  def new
    # Starts with the time right now, so the number shown on the form is for the right year,
    # and with Børkop as the place (Sted), which can be changed.
    @incident = Incident.new(occurred_at: Time.current.change(sec: 0), address: Incident::DEFAULT_PLACE)
    # A team leader who creates a call-out is its team leader. The admin picks one on the form.
    @incident.assign_crew({}, Current.user.id) if Current.user.team_leader?
  end

  def create
    # The number is never taken from the form: the model gives the next number in the year (see Incident#assign_number).
    @incident = Incident.new(incident_params.except(:incident_number, *CREW_PARAMS))
    @incident.assign_crew(incident_params[:crew], leader_id_for(@incident), **vehicle_params, **swap_params)

    if save_with_next_number(@incident)
      flash[:notice] = "Udrykning #{@incident.incident_number} er oprettet."
      redirect_to incident_path(@incident)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @incident = Incident.find(params[:id])
  end

  def update
    @incident = Incident.find(params[:id])

    @incident.assign_attributes(incident_params.except(*CREW_PARAMS))
    # Only when the crew was on the form (it always is), so other updates leave the crew alone.
    @incident.assign_crew(incident_params[:crew], leader_id_for(@incident), **vehicle_params, **swap_params) if incident_params.key?(:crew)

    if @incident.save
      flash[:notice] = "Udrykning #{@incident.incident_number} er gemt."
      redirect_to incident_path(@incident)
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @incident = Incident.find(params[:id])

    @incident.destroy
    flash[:notice] = "Udrykning #{@incident.incident_number} er slettet."
    redirect_to incidents_path
  end

  private
  # Who was team leader on the call-out:
  # - the admin account picks one on the form (it is not a real person, so it is never on the call-out itself)
  # - a team leader who creates a call-out is its leader; when editing, the leader stays who it was,
  #   and if it has none, they pick one on the form
  def leader_id_for(incident)
    return incident_params[:leader_id] if Current.user.admin? || incident.missing_leader?

    incident.new_record? ? Current.user.id : incident.leader.user_id
  end

  # Who sat in which vehicle and seat, for Incident#assign_crew. Left out when the form had no step 3.
  def vehicle_params
    return {} unless incident_params.key?(:vehicles)

    { vehicles: incident_params[:vehicles], seats: incident_params[:seats] }
  end

  # Who was relieved (step 4), for Incident#assign_crew.
  def swap_params
    { swaps: incident_params[:swaps].to_h.values, seats_after: incident_params[:seats_after].to_h }
  end

  # If two people create a call-out at the same moment, they can both be given the same number.
  # The database then refuses the second one, so it simply gets the next number and is saved again.
  def save_with_next_number(incident, attempts: 3)
    incident.save
  rescue ActiveRecord::RecordNotUnique
    attempts -= 1
    raise if attempts.zero?

    incident.incident_number = nil
    retry
  end

  def incident_params
    params.expect(incident: [
      :incident_number,
      :occurred_at,
      :departed_at,
      :arrived_at,
      :category_id,
      :incident_description,
      :address,
      :compensation,
      :vejle_incident_number,
      :leader_id,
      crew: {},       # { "user_id" => "deployed" | "not_deployed" }
      vehicles: {},   # { "user_id" => "vehicle_id" }, who sat in which vehicle (step 3)
      seats: {},      # { "user_id" => "seat" }, where in it: 0 is the driver's seat, 1 the passenger seat, 2 and up behind
      swaps: [ %i[ clock out_user_id in_user_id out_hours in_hours ] ], # who was relieved (step 4)
      seats_after: {} # { "02:30" => { "user_id" => "vehicle_id:seat" } }, who sat where after each swap
    ])
  end
end
