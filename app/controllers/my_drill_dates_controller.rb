# Your own date for a drill: "Jeg kan ikke den dag" before the drill, or a new date after a team leader pressed
# "Kom ikke". No one approves it; your hours come on the day you write (DrillTaking). Team leaders use it too.
class MyDrillDatesController < ApplicationController
  before_action :set_taking
  before_action :require_changeable, only: %i[ edit update ]

  def edit
    @attendance = @taking.attendance || @drill.attendances.new(user: Current.user)
    # After "Kom ikke" the form starts empty instead of on the day you missed.
    @attendance.held_at = nil if @attendance.no_show?
  end

  def update
    @attendance = @taking.attendance || @drill.attendances.new(user: Current.user)
    @attendance.assign_attributes(params.expect(drill_attendance: [ :held_at, :location, :note ]).merge(status: :moved))

    if @attendance.save
      redirect_to @drill, notice: "Din dato er gemt. Du får dine timer den dag.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # "Jeg kan alligevel": back to the drill's own day, while it hasn't been yet.
  def destroy
    @taking.attendance.destroy! if @taking.moved? && !@taking.no_show? && @drill.upcoming?
    redirect_to @drill, notice: "Du tager øvelsen på dagen.", status: :see_other
  end

  private
    def set_taking
      @drill = Drill.find(params.expect(:drill_id))
      @taking = @drill.taking_for(Current.user) or deny_access
    end

    def require_changeable
      deny_access unless @taking.changeable?
    end
end
