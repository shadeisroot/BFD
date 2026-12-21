# Andre timer: hours that don't come from a call-out (a meeting, a course …). They count in Løndata straight away.
# Team leaders and admin add them for anyone in the crew and can change or delete any entry; the entry shows
# who added it. A member adds hours for themself and can change or delete those (TimeEntry#editable_by?).
class TimeEntriesController < ApplicationController
  before_action :set_time_entry, only: %i[ edit update destroy ]
  before_action :require_editable, only: %i[ edit update destroy ]

  def new
    @time_entry = TimeEntry.new(occurred_on: Date.current, kind: TimeEntry::KINDS.first)
    @time_entry.people = { Current.user.id => 2 } unless leader?
  end

  def create
    @time_entry = TimeEntry.new(time_entry_params.merge(created_by: Current.user))
    if @time_entry.save
      redirect_to back_to_paycheck, notice: "Timerne er gemt."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @time_entry.update(time_entry_params)
      redirect_to back_to_paycheck, notice: "Timerne er ændret."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @time_entry.destroy!
    redirect_to back_to_paycheck, notice: "Timerne er slettet.", status: :see_other
  end

  private
    def set_time_entry
      @time_entry = TimeEntry.includes(participants: :user).find(params[:id])
    end

    def require_editable
      deny_access unless @time_entry.editable_by?(Current.user)
    end

    def leader?
      Current.user.can_manage_incidents_and_drills?
    end

    # people: { USER_ID => hours } for everyone who was there (see TimeEntry#people=).
    # A member can only put themself on it.
    def time_entry_params
      permitted = params.expect(time_entry: [ :kind, :occurred_on, :description, people: {} ])
      permitted[:people] = permitted[:people].to_h.slice(Current.user.id.to_s) unless leader?
      permitted
    end

    # Løndata on the entry's month.
    def back_to_paycheck
      paycheck_path(aar: @time_entry.occurred_on.year, maaned: @time_entry.occurred_on.month)
    end
end
