require "test_helper"

class DrillTest < ActiveSupport::TestCase
  setup do
    @drill = Drill.new(title: "Røgdykning", drill_type: "smoke_diving", held_at: Time.zone.local(2030, 3, 4, 18, 30))
  end

  test "is valid with title, type and start" do
    assert @drill.valid?
  end

  test "needs a known type" do
    @drill.drill_type = "parachute"
    assert_not @drill.valid?
  end

  test "end_time puts the end on the same day as the start" do
    @drill.end_time = "21:00"
    @drill.valid?
    assert_equal Time.zone.local(2030, 3, 4, 21, 0), @drill.ends_at
  end

  test "end must be after start" do
    @drill.end_time = "17:00"
    assert_not @drill.valid?
    assert @drill.errors[:ends_at].any?
  end

  test "type_name is Danish" do
    assert_equal "Røgdyk", @drill.type_name
  end

  test "upcoming and past" do
    assert_includes Drill.upcoming, drills(:one)
    assert_includes Drill.past, drills(:two)
  end

  test "deleting the leader keeps the drill" do
    drill = drills(:one)
    drill.leader.destroy
    assert_nil drill.reload.leader_id
  end

  test "hours is how long the drill lasts, 0 without an end time" do
    drill = Drill.new(held_at: Time.zone.local(2030, 3, 1, 18, 30), ends_at: Time.zone.local(2030, 3, 1, 21, 0))
    assert_equal 2.5, drill.hours
    drill.ends_at = nil
    assert_equal 0, drill.hours
  end
end
