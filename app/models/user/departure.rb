# Fratrådt: someone has left the fire brigade (left_on is the day).
#
# Their call-outs, drills, Andre timer and hours all stay, and the reports show "Mette Kjær Sørensen (fratrådt)".
# Everything personal except the name is deleted for good. They can't log in, and are not in the lists, on Løndata,
# on the Scoretavle or in the pickers (User.crew). If they come back, admin gives them a new email and a one-time code.
#
# Someone with hours can never be deleted, only marked as fratrådt.
module User::Departure
  extend ActiveSupport::Concern

  included do
    scope :active, -> { where(left_on: nil) }
    scope :left, -> { where.not(left_on: nil) }
    # The people in the fire brigade now. The admin account is not a real person, so it is not one of them.
    scope :crew, -> { active.where.not(role: :admin) }
    # The crew, plus the people already on something old, so it can still be changed after they left.
    scope :crew_and, ->(user_ids) { crew.or(where(id: user_ids).where.not(role: :admin)) }

    # Before the "dependent" ones, which would take their hours away first.
    before_destroy :keep_people_with_hours, prepend: true
  end

  class_methods do
    # Everyone with hours, or who had started by the latest drill (everyone in the crew takes those).
    def with_hours
      on_something = [ IncidentParticipation, DrillAttendance, TimeEntryParticipant ].map { |model| where(id: model.select(:user_id)) }
      latest_drill = Drill.past.maximum(:held_at)
      on_something << where.not(role: :admin).where(start_date: ..latest_drill.to_date) if latest_drill
      on_something.reduce(:or)
    end
  end

  def left?
    left_on.present?
  end

  def hours?
    self.class.with_hours.exists?(id)
  end

  # The name on call-outs, drills and other things from the past.
  def display_name
    left? ? "#{name} (fratrådt)" : name
  end

  # Can't be undone: the personal data is gone. An administrator is a member afterwards.
  # Columns are written directly, so an old record that no longer passes validation can still leave.
  def leave!
    transaction do
      write_down_drills
      led_drills.upcoming.update_all(leader_id: nil)
      sessions.destroy_all
      update_columns(left_on: Date.current, role: admin? ? "member" : role, team_id: nil,
                     email: nil, phone: nil, address: nil, date_of_birth: nil, start_date: nil, radio_number: nil, crew_number: nil,
                     password_digest: hash_secret(self.class.random_password), password_chosen_at: nil,
                     reset_code_digest: nil, reset_code_expires_at: nil, must_change_password: false,
                     profile_pending: false, updated_at: Time.current)
    end
    avatar.purge_later
  end

  # Back in the crew, as a new user who hasn't logged in yet. False when the email can't be used (see errors).
  def come_back(email:)
    update(left_on: nil, email: email, start_date: Date.current, profile_pending: true)
  end

  private
    # Which drills someone took follows from their start date, and that is deleted. So the ones they took on the
    # drill's day are written down, and what they had planned for later is removed.
    def write_down_drills
      drill_attendances = DrillAttendance.where(user: self)
      taken = Drill.past.where.not(id: drill_attendances.select(:drill_id)).select { |drill| drill.for?(self) }
      drill_attendances.where(held_at: Time.current..).or(drill_attendances.where(drill: Drill.upcoming.reorder(nil))).delete_all
      DrillAttendance.insert_all!(taken.map { |drill| { drill_id: drill.id, user_id: id, status: "attended", held_at: drill.held_at } }) if taken.any?
    end

    def keep_people_with_hours
      return unless hours?

      errors.add(:base, "#{name} har timer og kan ikke slettes, kun markeres som fratrådt")
      throw :abort
    end
end
