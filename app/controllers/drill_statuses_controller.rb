# Team leaders and admin, from "Hvem tager den hvornår" on a drill: set someone as fritaget, press "Kom ikke" for
# someone who didn't come on their day, or undo either. See DrillAttendance for what each means for the hours.
class DrillStatusesController < ApplicationController
  before_action :require_leader_or_admin

  def update
    drill = Drill.find(params.expect(:drill_id))
    user = drill.crew.active.find(params.expect(:user_id))
    taking = drill.taking_for(user)
    attendance = taking.attendance || drill.attendances.new(user: user)

    case params[:status]
    when "exempt"
      attendance.update!(status: :exempt)
      notice = "#{user.name} er fritaget."
    when "no_show"
      return redirect_to(drill, alert: "#{user.name}s dag er ikke kommet endnu.") unless taking.done? && !taking.exempt?

      attendance.update!(status: :no_show)
      notice = "#{user.name} kom ikke. Ingen timer, før #{user.first_name} har valgt en ny dato."
    else
      # Undo: back to their own date if they had one, else to the drill's day.
      if attendance.held_at
        attendance.update!(status: :moved)
      elsif attendance.persisted?
        attendance.destroy!
      end
      notice = "#{user.name} er sat tilbage."
    end

    redirect_to drill, notice: notice, status: :see_other
  end
end
