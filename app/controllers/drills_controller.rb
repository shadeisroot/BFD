class DrillsController < ApplicationController
  # Everyone can see drills. Only team leaders and admins can create, edit and delete them.
  before_action :require_leader_or_admin, except: %i[ index show ]
  before_action :set_drill, only: %i[ show edit update destroy ]

  # GET /drills or /drills.json
  # One page: the coming drills first, then the held ones with month headings, 20 at a time (?page=2).
  # ?type=smoke_diving shows only that type, in both parts. At the top: this year's held drills, in all and per type.
  def index
    @type = params[:type] if Drill::TYPES.key?(params[:type])
    drills = @type ? Drill.where(drill_type: @type) : Drill.all

    # includes loads the leaders in one query instead of one per drill.
    @upcoming = drills.upcoming.includes(:leader).to_a
    past = drills.past
    # How many held drills each month has, for the month headings: counted over all pages, e.g. { [2026, 11] => 3 }.
    @month_counts = past.pluck(:held_at).map(&:in_time_zone).group_by { |t| [ t.year, t.month ] }.transform_values(&:size)
    @pagy, @past = pagy(:offset, past.includes(:leader), limit: 20)

    this_year = Drill.past.where(held_at: Time.current.all_year).to_a
    @year_count = this_year.size
    @year_hours = this_year.sum(&:hours)
    @type_counts = this_year.group_by(&:drill_type).transform_values(&:size)
  end

  # GET /drills/1 or /drills/1.json, and /drills/1.ics: the calendar file behind Apple Kalender and Anden kalender.
  def show
    # A held drill shows the other drills of the same type instead of the calendar card.
    # Your own date for it (nil for the admin account), and for team leaders everyone's.
    @taking = @drill.taking_for(Current.user)
    @takings = @drill.takings if Current.user.can_manage_incidents_and_drills?

    unless @drill.upcoming?
      @same_type = Drill.where(drill_type: @drill.drill_type).where.not(id: @drill.id).order(held_at: :desc).includes(:leader).limit(3)
    end

    respond_to do |format|
      format.html
      format.json
      format.ics do
        # inline, so an iPhone shows the event right away instead of saving a file.
        send_data DrillCalendar.new(@drill, url: drill_url(@drill)).to_ics,
                  filename: "oevelse-#{@drill.held_at.to_date.iso8601}.ics", type: "text/calendar; charset=utf-8", disposition: "inline"
      end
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
      params.expect(drill: [ :title, :drill_type, :held_at, :end_time, :location, :leader_id, :description, :hours ])
    end
end
