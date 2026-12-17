# Andre timer: team leaders and admin add hours that don't come from a call-out (a meeting, a course …),
# for anyone in the crew. They count in Løndata straight away. Any team leader or admin can change or delete
# any entry; the entry shows who added it. The list of entries is on Løndata.
class TimeEntriesController < ApplicationController
  before_action :require_leader_or_admin
  before_action :set_time_entry, only: %i[ edit update destroy ]

  def new
    @time_entry = TimeEntry.new(occurred_on: Date.current, kind: TimeEntry::KINDS.first)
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

    # people: { USER_ID => hours } for everyone who was there (see TimeEntry#people=).
    def time_entry_params
      params.expect(time_entry: [ :kind, :occurred_on, :description, people: {} ])
    end

    # Løndata on the entry's month.
    def back_to_paycheck
      paycheck_path(aar: @time_entry.occurred_on.year, maaned: @time_entry.occurred_on.month)
    end
end
