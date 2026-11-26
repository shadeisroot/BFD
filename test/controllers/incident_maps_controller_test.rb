require "test_helper"

# Udrykningskort. The fixtures' two call-outs (2 November 2026) have no pin.
class IncidentMapsControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 11, 24, 12)
    @bob = users(:two) # a member: everyone logged in can see the map
    sign_in_as(@bob)
  end

  teardown { travel_back }

  def callout(number, time, lat: 55.64, lng: 9.67, **attrs)
    Incident.create!(incident_number: number, occurred_at: time, compensation: 1, latitude: lat, longitude: lng, **attrs)
  end

  def places
    JSON.parse(css_select("[data-controller='incident-map']").first["data-incident-map-places-value"])
  end

  test "opens on this month and is in the sidebar" do
    get incident_map_url
    assert_response :success
    assert_select "h1", "Udrykningskort"
    assert_select "span", "November 2026"
    assert_select "aside a[href=?]", incident_map_path, text: "Udrykningskort"
  end

  test "the station is on the map" do
    get incident_map_url
    station = JSON.parse(css_select("[data-controller='incident-map']").first["data-incident-map-station-value"])
    assert_equal "Industrivej 41, 7080 Børkop", station["address"]
    assert_in_delta 55.64022, station["lat"], 0.0001
  end

  test "call-outs at the same place share one pin, and the list says how many" do
    callout("201", Time.zone.local(2026, 11, 10), address: "Skolevej 2", incident_description: "Automatisk brandalarm")
    callout("202", Time.zone.local(2026, 11, 12), lat: 55.640001, lng: 9.670002, address: "Skolevej 2")
    callout("203", Time.zone.local(2026, 11, 14), lat: 55.70, lng: 9.70)

    get incident_map_url
    assert_equal [ 1, 2 ], places.map(&:size).sort
    assert_equal [ 202, 201 ], places.find { _1.size == 2 }.map { _1["number"] }, "newest first"
    assert_select "small span", text: "2 her i perioden", count: 2
  end

  test "counts the call-outs without a pin" do
    get incident_map_url
    assert_select "span", /2 uden pin vises ikke på kortet/ # the two fixtures
    assert_empty places

    Incident.update_all(latitude: 55.64, longitude: 9.67)
    get incident_map_url
    assert_select "span", /Alle 2 har en pin/
  end

  test "Mine shows only your own call-outs, with your role" do
    mine = callout("201", Time.zone.local(2026, 11, 10))
    mine.incident_participations.create!(user: @bob, role: :deployed, vehicle: Vehicle.create!(name: "Autosprøjte"), drove: true)
    callout("202", Time.zone.local(2026, 11, 11))

    get incident_map_url(vis: "mine")
    assert_equal [ 201 ], places.flatten.map { _1["number"] }
    assert_equal "Chauffør", places.flatten.first["my_role"]
    assert_select "small", "Du var chauffør"
  end

  test "year shows the whole year, and the arrows stop at the first call-out and today" do
    callout("1", Time.zone.local(2026, 2, 1))
    get incident_map_url(periode: "aar", aar: 2026)
    assert_select "span", "2026"
    assert_includes places.flatten.map { _1["number"] }, 1
    assert_select "a[aria-label=Næste]", 0
    assert_select "a[aria-label=Forrige]", 0
  end

  test "red pins are the last 30 days" do
    callout("201", Time.zone.local(2026, 11, 20))
    callout("202", Time.zone.local(2026, 9, 1), lat: 55.7, lng: 9.7)
    get incident_map_url(periode: "aar")
    recent = places.flatten.to_h { [ _1["number"], _1["recent"] ] }
    assert_equal({ 201 => true, 202 => false }, recent)
  end

  test "should require login" do
    sign_out
    get incident_map_url
    assert_redirected_to new_session_url
  end
end
