# Afløsning on a call-out: some of the crew went home along the way, and others may have taken over.
#
# Everyone has one incident_participation per call-out, however often they swap, so a person counts once.
# It says what they did from the start. What the swaps change is written beside it:
# from_start (false = only came as a replacement), paid_hours, later_leader and later_drove.
module Incident::Relief
  extend ActiveSupport::Concern

  included do
    # Rewritten from the form every time the crew is saved. Checked in swaps_are_fine, which gives readable messages.
    has_many :swaps, -> { order(:id) }, class_name: "IncidentSwap", inverse_of: :incident,
                                        dependent: :destroy, autosave: true, validate: false
    validate :swaps_are_fine, if: :crew_assigned?
  end

  # The swaps as they will be saved.
  def current_swaps
    swaps.reject(&:marked_for_destruction?)
  end

  # Who was there from when to when, and who sat where after each swap.
  def timeline
    CrewTimeline.new(self)
  end

  private
    # lines: from the form, [ { clock:, out_user_id:, in_user_id:, out_hours:, in_hours: } ].
    def build_swaps(lines)
      people = User.where.not(role: :admin).where(id: lines.flat_map { |line| line.values_at(:out_user_id, :in_user_id) }).index_by(&:id)

      swaps.each(&:mark_for_destruction)
      lines.each do |line|
        out_user, in_user = people.values_at(line[:out_user_id].to_i, line[:in_user_id].to_i)
        next unless out_user

        swaps.build(clock: line[:clock], out_user: out_user, out_hours: line[:out_hours],
                    in_user: in_user, in_hours: (line[:in_hours] if in_user))
      end
    end

    # Writes the result of the swaps on each person. Someone who came back has their hours added together.
    # Those who were there the whole time get no paid_hours, so they follow the call-out's compensation as always.
    # Someone who only came to relieve an Ej indsat is Ej indsat too.
    def apply_swaps(seats_after)
      self.seats_after = seats_after
      timeline = self.timeline
      _start, *moments = timeline.moments
      self.seats_after = moments.to_h { |moment| [ moment.clock, moment.places ] }

      drivers = moments.flat_map(&:driver_ids)
      crew.each do |participation|
        stints = timeline.stints_of(participation.user_id)
        participation.paid_hours = stints.all?(&:whole_callout?) ? nil : stints.sum { |stint| stint.hours.to_i }
        participation.later_leader = stints.any? { |stint| stint.from && stint.role == "leader" }
        participation.later_drove = !participation.drove? && drivers.include?(participation.user_id)
        participation.role = "not_deployed" if !participation.from_start? && stints.all? { |stint| stint.role == "not_deployed" }
      end
    end

    def swaps_are_fine
      current_swaps.reject(&:valid?).flat_map { |swap| swap.errors.map(&:message) }.each { |message| errors.add(:base, message) }
      timeline.problems.each { |message| errors.add(:base, message) }

      # Only checked when it's new, so old call-outs can still be edited if someone stops being team leader.
      crew.select { |p| p.later_leader? && p.later_leader_changed? && !p.user.team_leader? }.each do |participation|
        errors.add(:base, "#{participation.user.name} er ikke holdleder og kan ikke tage over som holdleder")
      end
    end
end
