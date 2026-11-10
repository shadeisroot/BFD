class DrillsController < ApplicationController
  before_action :set_drill, only: %i[ show edit update destroy ]

  # GET /drills or /drills.json
  def index
    @drills = Drill.all
  end

  # GET /drills/1 or /drills/1.json
  def show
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
        format.html { redirect_to @drill, notice: "Drill was successfully created." }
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
        format.html { redirect_to @drill, notice: "Drill was successfully updated.", status: :see_other }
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
      format.html { redirect_to drills_path, notice: "Drill was successfully destroyed.", status: :see_other }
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
      params.expect(drill: [ :title, :description, :held_at ])
    end
end
