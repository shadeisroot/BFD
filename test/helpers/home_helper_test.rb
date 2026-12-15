require "test_helper"

class HomeHelperTest < ActionView::TestCase
  test "the greeting is one word, as Danish writes it, and follows the time of day" do
    assert_equal "Godmorgen", greeting(Time.zone.local(2026, 12, 15, 7, 30))
    assert_equal "Goddag", greeting(Time.zone.local(2026, 12, 15, 12, 0))
    assert_equal "Godaften", greeting(Time.zone.local(2026, 12, 15, 19, 45))
  end
end
