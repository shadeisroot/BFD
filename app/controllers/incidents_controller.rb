class IncidentsController < ApplicationController
  # Everyone can see incidents. Only team leaders and admins can create, edit and delete them.
  before_action :require_leader_or_admin, except: %i[ index show ]

  def index
    @q = Incident.ransack(params[:q])
    @incidents = @q.result(distinct: true)
    @incidents = @incidents.order(Incident.arel_table[:occurred_at].desc.nulls_last, id: :desc) if @q.sorts.empty?

    # 25 at a time. ?page=2 in the URL gives the next 25. Search and sort above are kept,
    # because Pagy keeps the rest of the URL (?q[...]) in its page links.
    @pagy, @incidents = pagy(:offset, @incidents, limit: 25)
  end

  def show
    @incident = Incident.find(params[:id])
  end

  def new
    # Starts with the time right now, so the number shown on the form is for the right year.
    @incident = Incident.new(occurred_at: Time.current.change(sec: 0))
  end

  def create
    # The number is never taken from the form: the model gives the next number in the year (see Incident#assign_number).
    @incident = Incident.new(incident_params.except(:incident_number))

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

    if @incident.update(incident_params)
      flash[:notice] = "Incident updated succesfully!"
      redirect_to incident_path(@incident)
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @incident = Incident.find(params[:id])

    @incident.destroy
    flash[:notice] = "Incident deleted"
    redirect_to incidents_path
  end

  private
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
      :incident_description,
      :address,
      :compensation,
      :vejle_incident_number,
      user_ids: []
    ])
  end
end
