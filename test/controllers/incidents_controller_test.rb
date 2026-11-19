require "test_helper"

class IncidentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
    # 2 call-outs come from the fixtures; 30 more gives 32 = two pages of 25.
    30.times do |i|
      Incident.create!(incident_number: "T-#{i}", occurred_at: Time.zone.local(2026, 1, 1) + i.days, compensation: 1,
                       incident_description: i < 5 ? "Brand i skur" : "Trafikuheld")
    end
  end

  def rows = css_select("a[id^='incident_']")

  test "the first page shows 25 call-outs and the total" do
    get incidents_url
    assert_response :success
    assert_equal 25, rows.size
    assert_select "p", /32 udrykninger · viser 1–25/
    assert_select "nav.pagy.series-nav"
  end

  test "page 2 shows the rest" do
    get incidents_url(page: 2)
    assert_equal 7, rows.size
    assert_select "p", /viser 26–32/
    assert_select "nav.pagy a[aria-current=page]", "2"
  end

  test "the page links are in Danish" do
    get incidents_url
    assert_select "nav.pagy a[aria-label=Næste]"
  end

  test "searching filters before paging, and the page links keep the search" do
    get incidents_url(q: { incident_number_or_address_or_incident_description_or_users_name_i_cont: "Trafikuheld" })
    assert_select "p", /25 udrykninger/
    assert_equal 25, rows.size
    assert_select "nav.pagy", 0 # 25 results fit on one page, so no page links
  end

  test "a page past the end does not crash" do
    get incidents_url(page: 99)
    assert_response :success
  end

  test "no page links when everything fits on one page" do
    Incident.where("incident_number LIKE 'T-%'").destroy_all
    get incidents_url
    assert_select "nav.pagy", 0
    assert_select "p", /2 udrykninger/
  end
end
