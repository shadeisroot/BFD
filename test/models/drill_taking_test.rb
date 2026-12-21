require "test_helper"

# Drill hours on Løndata: everyone gets the drill's hours on the day they take it. users(:two) Bob is a member.
class DrillTakingTest < ActiveSupport::TestCase
  setup do
    travel_to Time.zone.local(2030, 3, 25, 12)
    @bob = users(:two)
    @drill = Drill.create!(title: "Røgdykning", drill_type: "smoke_diving", held_at: Time.zone.local(2030, 3, 10, 19), end_time: "21:30")
  end

  teardown { travel_back }

  def hours(month, user = @bob)
    Paycheck.new(user, Time.zone.local(2030, month).all_month).drill_hours
  end

  test "everyone gets the hours on the drill's day, but not the admin account or someone who started later" do
    assert_equal 3, hours(3)
    assert_equal 0, hours(3, users(:one))
    @bob.update!(start_date: Date.new(2030, 3, 11))
    assert_equal 0, hours(3)
  end

  test "an own date moves the hours to that day, and they come only when the day has come" do
    @drill.attendances.create!(user: @bob, status: :moved, held_at: Time.zone.local(2030, 4, 2, 18))
    assert_equal 0, hours(3)
    assert_equal 0, hours(4), "the day hasn't come yet"

    paycheck = Paycheck.new(@bob, Time.zone.local(2030, 4).all_month)
    assert_equal [ @drill ], paycheck.drills.map(&:drill), "listed as coming"
    travel_to Time.zone.local(2030, 4, 2, 20) do
      assert_equal 3, hours(4)
      assert_equal 3, Paycheck.months(@bob, 2030)[3]
    end
  end

  test "fritaget and Kom ikke give no hours; a new date after Kom ikke gives them on that day" do
    attendance = @drill.attendances.create!(user: @bob, status: :exempt)
    assert_equal 0, hours(3)
    assert_empty Paycheck.new(@bob, Time.zone.local(2030, 3).all_month).drills, "fritaget is not listed"

    attendance.update!(status: :no_show)
    assert_equal 0, hours(3)
    assert Paycheck.new(@bob, Time.zone.local(2030, 3).all_month).drills.first.no_show?

    attendance.update!(status: :moved, held_at: Time.zone.local(2030, 3, 26, 19))
    travel_to Time.zone.local(2030, 3, 27) do
      assert_equal 3, hours(3)
    end
  end

  test "a new date can't be before today" do
    attendance = @drill.attendances.new(user: @bob, status: :moved, held_at: Time.zone.local(2030, 3, 24, 19))
    assert_not attendance.valid?
    assert_includes attendance.errors[:held_at], "kan ikke være før i dag"
    attendance.held_at = Time.zone.local(2030, 3, 25, 8)
    assert attendance.valid?, "earlier today is fine"
  end

  test "the admin table and CSV count drill hours for everyone at once" do
    everyone = Paycheck.everyone(Time.zone.local(2030, 3).all_month)
    assert_equal 3, everyone.find { _1.user == @bob }.drill_hours
    assert_equal 3, everyone.find { _1.user == @bob }.hours
  end
end
