class DrillsController < ApplicationController
  # Everyone can see drills. Only team leaders and admins can create, edit and delete them.
  before_action :require_leader_or_admin, except: %i[ index show ]
  before_action :set_drill, only: %i[ show edit update destroy ]

  # GET /drills or /drills.json
  def index
    # Which tab is open: ?vis=afholdte shows past drills, anything else shows upcoming.
    @tab = params[:vis] == "afholdte" ? "afholdte" : "kommende"
    @upcoming_count = Drill.upcoming.count
    @past_count = Drill.past.count

    drills = @tab == "afholdte" ? Drill.past : Drill.upcoming
    # includes loads the leaders in one query instead of one per drill.
    @drills = drills.includes(:leader)
  end

  # GET /drills/1 or /drills/1.json
  def show
    # A held drill shows the other drills of the same type instead of the calendar card.
    unless @drill.upcoming?
      @same_type = Drill.where(drill_type: @drill.drill_type).where.not(id: @drill.id).order(held_at: :desc).includes(:leader).limit(3)
    end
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
      params.expect(drill: [ :title, :drill_type, :held_at, :end_time, :location, :leader_id, :description ])
    end
end
