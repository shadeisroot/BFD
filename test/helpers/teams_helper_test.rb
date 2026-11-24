require "test_helper"

class TeamsHelperTest < ActionView::TestCase
  test "a team's color comes from the color it picked" do
    assert_includes team_color(Team.new(color: "red")), "red"
    assert_includes team_color(Team.new(color: "teal")), "teal"
  end

  test "a color key works too (the color picker on the Hold form)" do
    assert_equal "bg-sky-100 text-sky-700", team_color("sky", :avatar)
    assert_equal "Blå", team_color("sky", :name)
  end

  test "no team, or an unknown color, is grey" do
    assert_includes team_color(nil), "slate"
    assert_includes team_color(Team.new(color: "nope")), "slate"
  end

  test "every color a team can pick has classes" do
    assert_equal Team::COLORS.sort, COLORS.keys.sort
  end

  test "team label" do
    assert_equal "Hold 1", team_label(Team.new(name: "Hold 1"))
    assert_equal "Uden hold", team_label(nil)
  end
end
