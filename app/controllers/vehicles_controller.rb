# Køretøjer: the station's vehicles. Only admins can see and change them (the sidebar link is admin only too).
# "Sæt på værksted" / "Sæt i drift" on the list is a normal update of the status.
class VehiclesController < ApplicationController
  before_action :require_admin
  before_action :set_vehicle, only: %i[ edit update destroy ]

  def index
    @vehicles = Vehicle.ordered

    # How many call-outs each vehicle has been on this year, e.g. { 1 => 131 }
    @used = IncidentParticipation.joins(:incident)
                                 .where(incidents: { occurred_at: Time.current.all_year })
                                 .where.not(vehicle_id: nil)
                                 .group(:vehicle_id)
                                 .distinct
                                 .count(:incident_id)
    # Vehicles that have never been on a call-out get a "Ny" label.
    @never_used = @vehicles.ids - IncidentParticipation.where.not(vehicle_id: nil).distinct.pluck(:vehicle_id)
  end

  def new
    @vehicle = Vehicle.new
  end

  def create
    @vehicle = Vehicle.new(vehicle_params)

    if @vehicle.save
      redirect_to vehicles_path, notice: "#{@vehicle.name} er oprettet."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @vehicle.update(vehicle_params)
      redirect_to vehicles_path, notice: "#{@vehicle.name} er gemt#{" og står nu som #{@vehicle.status_name.downcase}" if @vehicle.saved_change_to_status?}."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @vehicle.destroy
      redirect_to vehicles_path, notice: "#{@vehicle.name} er slettet."
    else
      redirect_to edit_vehicle_path(@vehicle), alert: @vehicle.errors.full_messages.to_sentence
    end
  end

  private
    def set_vehicle
      @vehicle = Vehicle.find(params[:id])
    end

    def vehicle_params
      params.expect(vehicle: [ :name, :vehicle_type, :plate, :callsign, :seats, :status ])
    end
end
