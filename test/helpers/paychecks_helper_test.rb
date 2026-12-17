require "test_helper"

class PaychecksHelperTest < ActionView::TestCase
  test "Måned opens on last month in its year, January in January, December for an earlier year" do
    assert_equal 11, default_paycheck_month(2026, Date.new(2026, 12, 17))
    assert_equal 1, default_paycheck_month(2027, Date.new(2027, 1, 10))
    assert_equal 12, default_paycheck_month(2026, Date.new(2027, 1, 10))
    assert_equal 12, default_paycheck_month(2025, Date.new(2026, 12, 17))
  end
end
