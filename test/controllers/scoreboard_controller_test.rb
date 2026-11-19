require "test_helper"

# Fixtures: Alice (users(:one), an administrator) and Bob (users(:two), a member) were each on
# one call-out on 2 November 2026, 1 hour each. Administrators are left out of the scoreboard.
class ScoreboardControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 11, 15, 12)
    sign_in_as(users(:one))
  end

  teardown { travel_back }

  test "shows the current year by default" do
    get scoreboard_url
    assert_response :success
    assert_select "p", /· 2026 · 2 udrykninger/
    assert_select "nav[aria-label=Periode] a[aria-current=page]", "År"
  end

  test "month still works when chosen" do
    get scoreboard_url(periode: "maaned", aar: 2026, maaned: 11)
    assert_select "p", /november 2026 · 2 udrykninger/
  end

  test "people with the same score share the place" do
    users(:one).member! # make Alice count, so Alice and Bob are tied
    get scoreboard_url
    places = css_select(".grid.grid-cols-\\[2\\.25rem_minmax\\(0\\,1fr\\)_4\\.75rem_3\\.75rem\\] > span:first-child").map(&:text).map(&:strip).compact_blank
    assert_equal %w[1 1], places
  end

  test "administrators are not on the scoreboard" do
    get scoreboard_url
    assert_select "a", text: users(:one).name, count: 0
    assert_select "a", text: users(:two).name
  end

  test "shows your own place" do
    sign_in_as(users(:two))
    get scoreboard_url
    assert_select "section", /Din placering\s+1\./
  end

  test "a month without call-outs says so" do
    get scoreboard_url(periode: "maaned", aar: 2026, maaned: 10)
    assert_select "div", "Ingen udrykninger i perioden."
  end

  test "year and all time" do
    get scoreboard_url(periode: "aar", aar: 2026)
    assert_select "p", /· 2026 ·/
    get scoreboard_url(periode: "alle")
    assert_select "p", /alle tider/
  end

  test "no arrows past the first call-out or past today" do
    get scoreboard_url
    assert_select "a[aria-label=Forrige]", 0 # 2026 is the first year with call-outs
    assert_select "a[aria-label=Næste]", 0   # and it is the current year
    get scoreboard_url(periode: "maaned", aar: 2026, maaned: 11)
    assert_select "a[aria-label=Forrige]", 0 # November 2026 is the first month with call-outs
    assert_select "a[aria-label=Næste]", 0   # and it is the current month
  end

  test "the arrow goes back when there is data before" do
    get scoreboard_url(periode: "maaned", aar: 2026, maaned: 12)
    assert_select "a[aria-label=Forrige][href*='maaned=11']"
  end

  test "sorting by hours" do
    get scoreboard_url(sorter: "timer")
    assert_select "p", /Flest timer/
  end

  test "nonsense in the URL falls back to this year" do
    get scoreboard_url(periode: "hack", maaned: 99)
    assert_response :success
    assert_select "p", /· 2026 ·/
  end

  test "should require login" do
    sign_out
    get scoreboard_url
    assert_redirected_to new_session_url
  end
end
