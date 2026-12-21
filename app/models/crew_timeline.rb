# Walks through the swaps on a call-out in order: who was there from when to when, with how many hours,
# and who sat where after each swap. Used both when saving (Incident::Relief) and when showing a call-out.
# The form does the same in app/javascript/lib/crew_timeline.js, so it can show the result while you fill it in.
#
# A place is "vehicle_id:seat". incident.seats_after has the places picked on the form after each swap. Places that
# don't fit who was there are ignored; the replacement then simply has the seat of the one who left.
class CrewTimeline
  # One stretch of time someone was there. from and to are clocks ("02:30"); nil is the start and the end of the call-out.
  Stint = Struct.new(:user_id, :role, :hours, :from, :to) do
    def whole_callout? = from.nil? && to.nil?
  end

  # Who sat where ({ user_id => place }) and who was holdleder, from this clock on. The first moment, the start, has no clock.
  Moment = Data.define(:clock, :places, :leader_id) do
    # { seat => user_id }
    def seats_in(vehicle)
      places.filter_map { |user_id, place| [ place.split(":").last.to_i, user_id ] if place.start_with?("#{vehicle.id}:") }.to_h
    end

    def driver_ids
      places.select { |_, place| place.end_with?(":0") }.keys
    end
  end

  # problems: messages about swaps that can't be right, e.g. someone going home who wasn't there.
  attr_reader :stints, :moments, :problems

  def initialize(incident)
    @started_at = incident.occurred_at
    @picked = incident.seats_after
    @stints = incident.start_crew.map { |p| Stint.new(p.user_id, p.role, p.usual_hours) }
    @places = incident.start_crew.select(&:place).to_h { |p| [ p.user_id, p.place ] }
    @vehicle_ids = vehicle_ids(@places)
    @problems = []
    @moments = [ moment(nil) ]
    incident.current_swaps.group_by { |swap| swap.clock.to_s }.sort_by { |clock, _| minutes_in(clock) }.each { |clock, swaps| relieve(clock, swaps) }
  end

  def stints_of(user_id)
    stints.select { |stint| stint.user_id == user_id }
  end

  private
    # Minutes since the call-out began, so 23:45 comes before 02:30 on a night call-out.
    def minutes_in(clock)
      return Float::INFINITY unless clock.match?(IncidentSwap::CLOCK)

      hour, minute = clock.split(":").map(&:to_i)
      started = @started_at&.in_time_zone
      (hour * 60 + minute - (started ? started.hour * 60 + started.min : 0)) % (24 * 60)
    end

    def on_site(user_id)
      stints.find { |stint| stint.user_id == user_id && stint.to.nil? }
    end

    # Everybody who leaves at this time leaves first, and then their replacements come.
    def relieve(clock, swaps)
      swaps.filter_map { |swap| leave(clock, swap) }.each { |swap, role, place| arrive(clock, swap, role, place) }

      picked = @picked[clock].then { |places| places.to_h.transform_keys(&:to_i) if places.is_a?(Hash) }
      @places = picked if picked && fits?(picked)
      @moments << moment(clock)
    end

    def leave(clock, swap)
      stint = on_site(swap.out_user_id)
      return problem("#{swap.out_user.name} var der ikke kl. #{clock} og kan ikke tage hjem") unless stint

      # Ej indsat keeps their 2 hours. Everyone else gets what was typed, also a replacement who goes home again.
      stint.hours = swap.out_hours unless stint.role == "not_deployed"
      stint.to = clock
      [ swap, stint.role, @places.delete(swap.out_user_id) ]
    end

    def arrive(clock, swap, role, place)
      if swap.in_user_id.nil?
        problem("Vælg hvem der tog over som holdleder efter #{swap.out_user.name}") if role == "leader"
      elsif on_site(swap.in_user_id)
        problem("#{swap.in_user.name} var der allerede kl. #{clock} og kan ikke afløse #{swap.out_user.name}")
      else
        # The replacement takes over the role. Whoever relieves an Ej indsat is Ej indsat too, with 2 hours.
        hours = role == "not_deployed" ? IncidentParticipation::NOT_DEPLOYED_HOURS : swap.in_hours
        stints << Stint.new(swap.in_user_id, role, hours, clock)
        @places[swap.in_user_id] = place if place
      end
    end

    def moment(clock)
      Moment.new(clock, @places.dup, stints.find { |stint| stint.role == "leader" && stint.to.nil? }&.user_id)
    end

    def fits?(places)
      places.values.uniq.size == places.size &&
        (vehicle_ids(places) - @vehicle_ids).empty? &&
        places.keys.all? { |user_id| on_site(user_id)&.role.in?(%w[leader deployed]) }
    end

    def vehicle_ids(places)
      places.values.map { |place| place.to_s.split(":").first }.uniq
    end

    def problem(message)
      @problems << message
      nil
    end
end
