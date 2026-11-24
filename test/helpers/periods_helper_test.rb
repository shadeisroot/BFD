require "test_helper"

class PeriodsHelperTest < ActionView::TestCase
  test "period labels" do
    assert_equal "november 2026", period_label("maaned", 2026, 11)
    assert_equal "2026", period_label("aar", 2026, 11)
    assert_equal "alle tider", period_label("alle", 2026, 11)
  end

  test "count labels use one or many" do
    assert_equal "1 udrykning", count_label(1, "udrykning", "udrykninger")
    assert_equal "0 udrykninger", count_label(0, "udrykning", "udrykninger")
    assert_equal "3 udrykninger", count_label(3, "udrykning", "udrykninger")
  end
end
