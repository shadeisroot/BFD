require "test_helper"

class NavigationHelperTest < ActionView::TestCase
  test "nav_icon draws the named icon with the given classes" do
    icon = nav_icon(:home, "h-5 w-5 text-slate-400")

    assert_includes icon, %(class="h-5 w-5 text-slate-400")
    assert_includes icon, %(aria-hidden="true")
    assert_includes icon, NavigationHelper::NAV_ICON_PATHS[:home]
  end

  test "nav_icon refuses an unknown icon" do
    assert_raises(KeyError) { nav_icon(:nope, "h-5 w-5") }
  end
end
