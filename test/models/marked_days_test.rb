require "test_helper"

class MarkedDaysTest < ActiveSupport::TestCase
  setup do
    @bob = users(:two)
    @today = Date.new(2026, 12, 1)
  end

  test "a birthday today is shown as today's, not in the list" do
    @bob.update!(date_of_birth: Date.new(1976, 12, 1))
    days = MarkedDays.new(@today)

    assert_equal [ [ @bob, :birthday, 50 ] ], days.today.map { |d| [ d.user, d.kind, d.years ] }
    assert days.today.first.round?
    assert_not_includes days.birthdays.map(&:user), @bob
  end

  test "coming birthdays within 45 days, soonest first" do
    @bob.update!(date_of_birth: Date.new(1990, 12, 20))
    days = MarkedDays.new(@today)
    assert_equal [ 19 ], days.birthdays.select { |d| d.user == @bob }.map(&:days)

    @bob.update!(date_of_birth: Date.new(1990, 2, 1))
    assert_empty MarkedDays.new(@today).birthdays.select { |d| d.user == @bob }
  end

  test "a birthday early in the year shows from December" do
    @bob.update!(date_of_birth: Date.new(1990, 1, 3))
    day = MarkedDays.new(Date.new(2026, 12, 30)).birthdays.find { |d| d.user == @bob }
    assert_equal Date.new(2027, 1, 3), day.date
    assert_equal 37, day.years
  end

  test "jubilæer come every 5 years" do
    @bob.update!(start_date: Date.new(2001, 12, 1))
    assert_equal [ [ :jubilee, 25 ] ], MarkedDays.new(@today).today.select { |d| d.user == @bob }.map { |d| [ d.kind, d.years ] }

    @bob.update!(start_date: Date.new(2002, 12, 1))
    assert_empty MarkedDays.new(@today).today.select { |d| d.user == @bob }
  end

  test "someone who started this year has no jubilæum" do
    @bob.update!(start_date: @today)
    assert_empty MarkedDays.new(@today).today.select { |d| d.user == @bob }
  end

  test "29 February is marked on 28 February in other years" do
    @bob.update!(date_of_birth: Date.new(2000, 2, 29))
    assert_equal [ @bob ], MarkedDays.new(Date.new(2027, 2, 28)).today.map(&:user)
  end

  test "the admin account has no mærkedage" do
    users(:one).update!(date_of_birth: Date.new(1980, 12, 1))
    assert_not_includes MarkedDays.new(@today).today.map(&:user), users(:one)
  end
end
