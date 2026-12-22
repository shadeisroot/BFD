# How one person takes one drill: on the drill's day, or on their own date (DrillAttendance), or not at all
# (fritaget, or "Kom ikke"). They get the drill's hours when their day has come, unless they are fritaget or didn't come.
# Nothing is stored for this, so Løndata follows straight away when a date or the drill's hours change.
DrillTaking = Data.define(:drill, :user, :attendance) do
  # The takings whose day is in the period, for these people. Fritaget ones are left out: they are not taking it.
  def self.within(range, users)
    drills = Drill.where(held_at: range).or(Drill.where(id: DrillAttendance.where(held_at: range).select(:drill_id)))
    drills.includes(:attendances).flat_map do |drill|
      by_user = drill.attendances.index_by(&:user_id)
      users.filter_map do |user|
        attendance = by_user[user.id]
        next unless drill.for?(user, attendance)

        taking = new(drill: drill, user: user, attendance: attendance)
        taking if range.cover?(taking.held_at) && !taking.exempt?
      end
    end
  end

  # The day they take it. After "Kom ikke" it is the day they missed, until they pick a new one.
  def held_at
    attendance&.held_at || drill.held_at
  end

  def location
    moved? ? attendance.location : drill.location
  end

  def moved?
    attendance&.held_at.present? && !exempt? && !attendance.attended?
  end

  def exempt?
    attendance&.exempt? || false
  end

  def no_show?
    attendance&.no_show? || false
  end

  # Their day has come.
  def done?
    held_at <= Time.current
  end

  def paid?
    done? && !exempt? && !no_show?
  end

  def hours
    paid? ? drill.hours : 0
  end

  # They may write a new date: before their day, or after "Kom ikke". Not when fritaget.
  def changeable?
    !exempt? && (no_show? || !done?)
  end
end
