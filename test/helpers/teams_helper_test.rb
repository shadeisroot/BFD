require "test_helper"

class TeamsHelperTest < ActionView::TestCase
  test "teams 1 to 3 keep their old colors" do
    assert_includes team_color("1"), "red"
    assert_includes team_color("2"), "sky"
    assert_includes team_color("3"), "emerald"
  end

  test "new teams get a color by themselves" do
    assert_includes team_color("4"), "amber"
    assert_includes team_color("5"), "violet"
  end

  test "after the last color it starts over" do
    assert_equal team_color("1"), team_color((TEAM_COLORS.size + 1).to_s)
  end

  test "no team is grey" do
    assert_includes team_color(nil), "slate"
    assert_includes team_color(""), "slate"
  end

  test "avatar, badge and dot are different classes" do
    assert_equal "bg-red-100 text-red-700", team_color("1", :avatar)
    assert_equal "bg-red-700", team_color("1", :dot)
  end
end
