require "test_helper"

class MultiYearStatisticsTest < ActiveSupport::TestCase
  setup do
    # Far from the fixtures' call-outs (2026). 2043 is "this year", up to 15 March.
    { 2040 => [ 1, 7, 7 ], 2041 => [ 2 ], 2042 => [ 7, 7, 12 ], 2043 => [ 1, 1, 2, 2, 3 ] }.each do |year, months|
      months.each { |month| Incident.create!(occurred_at: Time.zone.local(year, month, 5, 12), compensation: 3) }
    end
    Incident.last.incident_participations.create!(user: users(:one), role: :deployed)
  end

  def stats(period = nil)
    MultiYearStatistics.new(first_year: 2040, period: period, today: Date.new(2043, 3, 15))
  end

  test "adds the years up, but only whole years count in the averages" do
    assert_equal [ 2040, 2041, 2042, 2043 ], stats.years.map(&:year)
    assert_equal 12, stats.count
    assert_equal 3, stats.hours
    assert_equal 2, stats.average_count, "3 + 1 + 3 over 3 years"
    assert_equal 2043, stats.busiest_year.year
    assert_equal [ 6, 1.3 ], stats.busiest_month, "July: 2 + 0 + 2 over 3 years"
    assert_equal [ 1, 2 ], stats.month_range
  end

  test "categories in every year, most used first and the ones without a category last" do
    Incident.where(occurred_at: Time.zone.local(2042).all_year).update_all(category_id: 2)
    Incident.where(occurred_at: Time.zone.local(2041).all_year).update_all(category_id: 14)
    assert_equal [ [ 2, [ 0, 0, 3, 0 ] ], [ 14, [ 0, 1, 0, 0 ] ], [ nil, [ 3, 0, 0, 5 ] ] ], stats.categories
  end

  test "a period shows the last years, and one that reaches too far back shows all of them" do
    assert_equal [ 3 ], stats.periods
    assert_equal [ 2041, 2042, 2043 ], stats(3).years.map(&:year)
    assert_equal 4, stats(5).years.size
    assert_nil stats(5).period
  end

  test "the first year has no averages yet" do
    first = MultiYearStatistics.new(first_year: 2043, today: Date.new(2043, 3, 15))
    assert_equal 5, first.count
    assert_nil first.average_count
    assert_nil first.busiest_month
  end
end
