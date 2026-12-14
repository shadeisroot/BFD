require "test_helper"

class DrillsHelperTest < ActionView::TestCase
  test "drill_hours_text rounds down to the half hour" do
    assert_equal "2½ timer", drill_hours_text(2.5)
    assert_equal "2½ timer", drill_hours_text(2.75)
    assert_equal "1 time", drill_hours_text(1)
    assert_equal "1½ timer", drill_hours_text(1.5)
    assert_equal "5 timer", drill_hours_text(5)
    assert_equal "45 min", drill_hours_text(0.75)
  end
end
