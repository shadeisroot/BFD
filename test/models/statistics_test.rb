require "test_helper"

class StatisticsTest < ActiveSupport::TestCase
  # Far from the fixtures' call-outs (2026), so only the ones made here count.
  def callout(time, compensation: 3, crew: {})
    Incident.create!(occurred_at: time, compensation: compensation).tap do |incident|
      crew.each { |user, role| incident.incident_participations.create!(user: user, role: role) }
    end
  end

  setup do
    @bob, @carl = users(:one), users(:two)
    # 2041 is "this year", up to 15 March. 2040 is the year before.
    @today = Date.new(2041, 3, 15)
    callout(Time.zone.local(2041, 1, 7, 23, 30), crew: { @bob => :deployed, @carl => :not_deployed }) # Monday night
    callout(Time.zone.local(2041, 1, 12, 14, 0), crew: { @bob => :deployed })                          # Saturday
    callout(Time.zone.local(2041, 3, 2, 8, 15), compensation: 4, crew: { @bob => :deployed })          # Saturday
    callout(Time.zone.local(2041, 3, 2, 8, 50))                                                        # same day
    callout(Time.zone.local(2041, 3, 20, 10, 0))                                                       # after today
    callout(Time.zone.local(2040, 2, 1, 12, 0), crew: { @bob => :deployed })
    callout(Time.zone.local(2040, 3, 10, 12, 0))
    callout(Time.zone.local(2040, 3, 16, 12, 0))                                                       # after the same date
    @stats = Statistics.new(2041, today: @today)
  end

  test "this year counts up to today and is compared with the year before up to the same date" do
    assert_not @stats.finished?
    assert_equal 4, @stats.count
    assert_equal 2, @stats.previous_count
    assert_equal 100, Statistics.change(@stats.count, @stats.previous_count)
    # 3 + 2 (Ej indsat) + 3 + 4, and last year 3 up to 15 March
    assert_equal 12, @stats.hours
    assert_equal 3, @stats.previous_hours
  end

  test "crew, night and weekend" do
    assert_equal 1.0, @stats.average_crew, "4 places on 4 call-outs"
    assert_equal 2, @stats.people
    assert_equal 1, @stats.night
    assert_equal 3, @stats.weekend
    assert_equal 75, @stats.percent(@stats.weekend)
  end

  test "months and the running total stop at today" do
    assert_equal [ 2, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0 ], @stats.months
    assert_equal [ 2, 2, 4, nil, nil, nil, nil, nil, nil, nil, nil, nil ], @stats.running_total
    assert_equal [ 0, 1, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0 ], @stats.previous_months, "the whole year before"
    assert_equal 3, @stats.previous_running_total.last
  end

  test "weekday and time of day, Monday first in 3-hour slots" do
    assert_equal 1, @stats.grid[0][7], "Monday 23:30"
    assert_equal 1, @stats.grid[5][4], "Saturday 14:00"
    assert_equal 2, @stats.grid[5][2], "Saturday 08:15 and 08:50"
    assert_equal [ 5, 3 ], @stats.busiest_weekday
    assert_equal [ 2, 2 ], @stats.busiest_slot
    assert_equal [ Date.new(2041, 3, 2), 2 ], @stats.busiest_day
    assert_equal 0.4, @stats.per_week, "4 call-outs over 74 days"
  end

  test "categories, most used first, compared with the same period the year before" do
    ids = { [ 1, 7 ] => 2, [ 1, 12 ] => 14, [ 3, 2 ] => 14, [ 3, 20 ] => 72 }
    Incident.where(occurred_at: Time.zone.local(2041).all_year).each { |i| i.update!(category_id: ids[[ i.occurred_at.month, i.occurred_at.day ]]) }
    Incident.find_by!(occurred_at: Time.zone.local(2041, 3, 2, 8, 50)).update!(category_id: nil)
    Incident.where(occurred_at: Time.zone.local(2040).all_year).update_all(category_id: 14)

    assert_equal [ [ 14, 2, 2 ], [ 2, 1, 0 ], [ nil, 1, 0 ] ], @stats.categories.map { |c| [ c.id, c.count, c.previous ] }

    alarms = @stats.for_category(14)
    assert_equal [ 2, 2, 7 ], [ alarms.count, alarms.previous_count, alarms.hours ]
    assert_equal [ 1, 0, 1 ], alarms.months.first(3)
    assert_equal 0, @stats.for_category(2).previous_count, "there was a year before, just none of these"
    assert_equal 1, @stats.for_category(nil).count
    assert_nil Statistics.new(2040, today: @today).categories.first.previous, "2039 has no call-outs"
  end

  test "a year that is over is compared with the whole year before" do
    stats = Statistics.new(2040, today: @today)
    assert stats.finished?
    assert_equal Date.new(2040, 12, 31), stats.last_day
    assert_equal 3, stats.count
    assert_nil stats.previous_count, "2039 has no call-outs"
    assert_nil stats.previous_months
  end

  test "a year without call-outs" do
    stats = Statistics.new(2045, today: Date.new(2045, 6, 1))
    assert_equal 0, stats.count
    assert_equal 0.0, stats.average_crew
    assert_equal 0, stats.percent(0)
    assert_nil stats.busiest_weekday
    assert_nil stats.busiest_day
  end
end
