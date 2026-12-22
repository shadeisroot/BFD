require "test_helper"

class DanishDatesHelperTest < ActionView::TestCase
  test "dates in Danish" do
    date = Date.new(2026, 11, 29)
    assert_equal "nov", short_month(date)
    assert_equal "29. november", day_and_month(date)
    assert_equal "29. november 2026", full_date(date)
    assert_equal "søndag 29. november", weekday_and_date(date)
    assert_equal "søndag 29. november 2026", weekday_and_full_date(date)
  end
end
