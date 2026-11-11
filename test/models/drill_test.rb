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

  test "team must be 1 to 4 or empty" do
    @drill.team_number = "7"
    assert_not @drill.valid?
    @drill.team_number = ""
    assert @drill.valid?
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

  test "open_to only lets your own team join a team drill" do
    user = users(:one)
    user.team_number = "1"
    drill = drills(:one)
    drill.team_number = "2"
    assert_not drill.open_to?(user)
    drill.team_number = "1"
    assert drill.open_to?(user)
  end

  test "deleting the leader keeps the drill" do
    drill = drills(:one)
    drill.leader.destroy
    assert_nil drill.reload.leader_id
  end
end
