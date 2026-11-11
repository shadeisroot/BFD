class DrillsController < ApplicationController
  # Everyone can see drills (and sign up, in DrillSignupsController). Only team leaders and admins can create, edit and delete them.
  before_action :require_leader_or_admin, except: %i[ index show ]
  before_action :set_drill, only: %i[ show edit update destroy ]

  # GET /drills or /drills.json
  def index
    # Which tab is open: ?vis=afholdte shows past drills, anything else shows upcoming.
    @tab = params[:vis] == "afholdte" ? "afholdte" : "kommende"
    @upcoming_count = Drill.upcoming.count
    @past_count = Drill.past.count

    drills = @tab == "afholdte" ? Drill.past : Drill.upcoming
    # includes loads leaders and participants in a few queries instead of one per drill.
    @drills = drills.includes(:leader, drill_participations: :user)

    # The logged-in user's own sign-ups on these drills, looked up by drill id.
    @my_signups = Current.user.drill_participations.where(drill: @drills).index_by(&:drill_id)
  end

  # GET /drills/1 or /drills/1.json
  def show
    # Everyone signed up, sorted by name, with their user loaded in the same query.
    @participations = @drill.drill_participations.includes(:user).sort_by { |p| p.user.name }
    @my_signup = @participations.find { |p| p.user_id == Current.user.id }
  end

  # GET /drills/new
  def new
    @drill = Drill.new
  end

  # GET /drills/1/edit
  def edit
  end

  # POST /drills or /drills.json
  def create
    @drill = Drill.new(drill_params)

    respond_to do |format|
      if @drill.save
        format.html { redirect_to drills_path, notice: "Øvelsen er oprettet." }
        format.json { render :show, status: :created, location: @drill }
      else
        format.html { render :new, status: :unprocessable_content }
        format.json { render json: @drill.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH/PUT /drills/1 or /drills/1.json
  def update
    respond_to do |format|
      if @drill.update(drill_params)
        format.html { redirect_to drills_path, notice: "Øvelsen er gemt.", status: :see_other }
        format.json { render :show, status: :ok, location: @drill }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.json { render json: @drill.errors, status: :unprocessable_content }
      end
    end
  end

  # DELETE /drills/1 or /drills/1.json
  def destroy
    @drill.destroy!

    respond_to do |format|
      format.html { redirect_to drills_path, notice: "Øvelsen er slettet.", status: :see_other }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_drill
      @drill = Drill.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def drill_params
      params.expect(drill: [ :title, :drill_type, :held_at, :end_time, :location, :leader_id, :team_number, :description ])
    end
end
