require "test_helper"
require "open3"

# The rules for afløsning are written twice: CrewTimeline here decides what is saved, and
# app/javascript/lib/crew_timeline.js shows it while the form is filled in. Every call-out below goes through both,
# and they must agree on the hours, who sat where and who was holdleder. A new rule needs a new call-out here.
#
# Every call-out starts at 22:30 and pays 8 hours. In the truck: Carl (holdleder), Bob (drives) and Eva. Ida is Ej indsat.
class CrewTimelineTest < ActiveSupport::TestCase
  RUNNER = Rails.root.join("test/javascript/crew_timeline_runner.mjs").to_s

  # swaps: [ clock, who went home, who took over, hours for the one who went home, hours typed for the replacement ].
  # Without the last one the form works the replacement's hours out. seats_after: seats picked by hand after a swap.
  CALLOUTS = {
    "the replacement gets what is left of the hours" => {
      swaps: [ [ "02:30", :eva, :finn, 2 ] ],
      hours: { carl: 8, bob: 8, eva: 2, finn: 6, ida: 2 }
    },
    "hours typed by hand stay" => {
      swaps: [ [ "02:30", :eva, :finn, 5, 5 ] ],
      hours: { carl: 8, bob: 8, eva: 5, finn: 5, ida: 2 }
    },
    "going home without a replacement" => {
      swaps: [ [ "00:15", :eva, nil, 3 ] ],
      hours: { carl: 8, bob: 8, eva: 3, ida: 2 }
    },
    "whoever relieves an Ej indsat gets 2 hours, and so does the Ej indsat" => {
      swaps: [ [ "01:00", :ida, :finn, 1 ] ],
      hours: { carl: 8, bob: 8, eva: 8, ida: 2, finn: 2 }
    },
    "a replacement who goes home shares their own hours with the next one" => {
      swaps: [ [ "00:30", :eva, :finn, 2 ], [ "03:00", :finn, :gry, 4 ] ],
      hours: { carl: 8, bob: 8, eva: 2, finn: 4, gry: 2, ida: 2 }
    },
    "someone who comes back gets both parts" => {
      swaps: [ [ "00:30", :eva, :finn, 2 ], [ "04:30", :finn, :eva, 5 ] ],
      hours: { carl: 8, bob: 8, eva: 3, finn: 5, ida: 2 }
    },
    "times after midnight come after the ones before, whatever order they are typed in" => {
      swaps: [ [ "02:30", :finn, :gry, 3 ], [ "23:45", :eva, :finn, 1 ] ],
      hours: { carl: 8, bob: 8, eva: 1, finn: 3, gry: 4, ida: 2 }
    },
    "another holdleder takes over" => {
      swaps: [ [ "02:00", :carl, :dina, 4 ] ],
      hours: { carl: 4, dina: 4, bob: 8, eva: 8, ida: 2 }, leader: :dina
    },
    "two at the same time, with the seats picked by hand" => {
      swaps: [ [ "02:00", :bob, :finn, 3 ], [ "02:00", :eva, :gry, 4 ] ],
      seats_after: { "02:00" => { carl: 1, gry: 0, finn: 2 } },
      hours: { carl: 8, bob: 3, eva: 4, finn: 5, gry: 4, ida: 2 }, seats: { carl: 1, gry: 0, finn: 2 }
    },
    "the replacement gets the seat" => {
      swaps: [ [ "02:00", :bob, :finn, 3 ] ],
      hours: { carl: 8, bob: 3, eva: 8, finn: 5, ida: 2 }, seats: { carl: 1, finn: 0, eva: 2 }
    }
  }.freeze

  setup do
    @people = { carl: :team_leader, dina: :team_leader, bob: :member, eva: :member, finn: :member, gry: :member, ida: :member }.to_h do |name, role|
      [ name, User.create!(name: name.to_s.capitalize, email: "#{name}@example.org", password: "secret123", role: role) ]
    end
    @names = @people.to_h { |name, user| [ user.id, name ] }
    @truck = Vehicle.create!(name: "Autosprøjte", seats: 6)
  end

  test "the form and what is saved agree" do
    form_results.zip(CALLOUTS) do |form, (title, expected)|
      callout = save(expected, form["rows"])
      last = callout.timeline.moments.last

      assert_equal expected[:hours], form["hours"].transform_keys { |id| who(id) }, "Hours on the form: #{title}"
      assert_equal expected[:hours], callout.crew.to_h { |p| [ who(p.user_id), p.hours ] }, "Saved hours: #{title}"

      assert_equal callout.timeline.moments.drop(1).map { |m| [ m.clock, m.places, m.leader_id ] },
                   form["moments"].map { |m| [ m["clock"], m["places"].transform_keys(&:to_i), m["leader"] ] }, "Seats and holdleder: #{title}"
      assert_equal expected.fetch(:leader, :carl), who(last.leader_id), "Holdleder at the end: #{title}"
      assert_equal expected[:seats], last.seats_in(@truck).to_h { |seat, id| [ who(id), seat ] }, "Seats at the end: #{title}" if expected[:seats]
    end
  end

  private
    def id_of(name) = @people.fetch(name).id

    def who(id) = @names.fetch(id.to_i)

    def place(seat) = "#{@truck.id}:#{seat}"

    def seats_after(callout)
      callout.fetch(:seats_after, {}).transform_values { |seats| seats.to_h { |name, seat| [ id_of(name).to_s, place(seat) ] } }
    end

    # What the form works out, for all the call-outs at once.
    def form_results
      crew = [ { id: id_of(:carl), role: "leader", hours: "8", place: place(1) }, { id: id_of(:bob), role: "deployed", hours: "8", place: place(0) },
               { id: id_of(:eva), role: "deployed", hours: "8", place: place(2) }, { id: id_of(:ida), role: "not_deployed", hours: 2 } ]
      people = @people.values.to_h { |user| [ user.id, { name: user.name, leads: user.team_leader? } ] }
      callouts = CALLOUTS.values.map do |callout|
        rows = callout[:swaps].map do |clock, out, into, out_hours, in_hours|
          { clock: clock, out_user_id: id_of(out), in_user_id: into && id_of(into), out_hours: out_hours, in_hours: in_hours }
        end
        { crew: crew, people: people, startedAt: "22:30", rows: rows, seats_after: seats_after(callout) }
      end

      output, errors, status = Open3.capture3("node", RUNNER, stdin_data: callouts.to_json)
      assert status.success?, errors
      JSON.parse(output)
    rescue Errno::ENOENT
      raise if ENV["CI"]
      skip "Node is not installed, so the form's side can't be checked here"
    end

    # Saves the call-out the way the form sends it.
    def save(callout, rows)
      incident = Incident.new(occurred_at: Time.zone.local(2031, 3, 1, 22, 30), compensation: 8)
      incident.assign_crew({ id_of(:bob) => "deployed", id_of(:eva) => "deployed", id_of(:ida) => "not_deployed" }, id_of(:carl),
                           vehicles: { id_of(:carl) => @truck.id, id_of(:bob) => @truck.id, id_of(:eva) => @truck.id },
                           seats: { id_of(:carl) => 1, id_of(:bob) => 0, id_of(:eva) => 2 },
                           swaps: rows.map(&:symbolize_keys), seats_after: seats_after(callout))
      incident.save!
      Incident.find(incident.id)
    end
end
