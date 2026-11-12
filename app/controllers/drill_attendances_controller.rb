# Attendance on a drill: a team leader or admin ticks off who was there.
# Members can only see the result on the drill's page.
class DrillAttendancesController < ApplicationController
  before_action :require_leader_or_admin
  before_action :set_drill

  # GET /drills/:drill_id/attendance/edit
  def edit
  end

  # PATCH /drills/:drill_id/attendance
  def update
    # The picker sends the ids of everyone ticked off, plus "" so that an empty list also arrives.
    # Setting user_ids adds the new people and removes the ones who were unticked.
    @drill.user_ids = Array(params.dig(:drill, :user_ids)).compact_blank
    redirect_to @drill, notice: "Fremmøde er gemt.", status: :see_other
  end

  private
    def set_drill
      @drill = Drill.find(params.expect(:drill_id))
    end
end
