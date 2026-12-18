require "test_helper"

# Køretøjer: admin only. users(:one) Alice is the admin, users(:two) Bob a member.
class VehiclesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @vehicle = Vehicle.create!(name: "Autosprøjte", vehicle_type: "Sprøjte", plate: "AB 12 345", callsign: "Vejle 1-1", seats: 6)
    sign_in_as(users(:one))
  end

  test "only admins can see Køretøjer, and only admins have it in the sidebar" do
    get vehicles_url
    assert_response :success
    assert_select "aside a[href=?]", vehicles_path, text: "Køretøjer"
    assert_select "##{ActionView::RecordIdentifier.dom_id(@vehicle)}", /Autosprøjte.*Sprøjte · 6 pladser.*I drift.*AB 12 345.*Vejle 1-1/m

    sign_in_as(users(:two))
    get vehicles_url
    assert_redirected_to root_url
    get root_url
    assert_select "aside a[href=?]", vehicles_path, count: 0
  end

  test "create, edit and delete a vehicle" do
    post vehicles_url, params: { vehicle: { name: "Vandtender", vehicle_type: "Vandtender", seats: 2 } }
    tender = Vehicle.find_by!(name: "Vandtender")
    assert_redirected_to vehicles_url
    assert_equal "Vandtender er oprettet.", flash[:notice]

    patch vehicle_url(tender), params: { vehicle: { callsign: "Vejle 1-2" } }
    assert_equal "Vejle 1-2", tender.reload.callsign

    delete vehicle_url(tender)
    assert_equal "Vandtender er slettet.", flash[:notice]
    assert_not Vehicle.exists?(tender.id)
  end

  test "a bad vehicle shows the form again with the errors" do
    post vehicles_url, params: { vehicle: { name: "autosprøjte", seats: 0 } }
    assert_response :unprocessable_entity
    assert_select "#error_explanation li", /er allerede navnet på et andet køretøj/
    assert_select "#error_explanation li", /skal være et helt tal fra 1 til 20/
  end

  test "the list's button puts a vehicle in the workshop and back" do
    patch vehicle_url(@vehicle), params: { vehicle: { status: "workshop" } }
    assert @vehicle.reload.workshop?
    assert_equal "Autosprøjte er gemt og står nu som på værksted.", flash[:notice]

    get vehicles_url
    assert_select "button", "Sæt i drift"
  end

  test "a vehicle used on call-outs is not deleted" do
    incidents(:one).incident_participations.create!(user: users(:two), vehicle: @vehicle)
    assert_no_difference("Vehicle.count") { delete vehicle_url(@vehicle) }
    assert_redirected_to edit_vehicle_url(@vehicle)
  end

  test "the list counts this year's call-outs and marks never-used vehicles as new" do
    travel_to Time.zone.local(2030, 6, 1) do
      sign_in_as(users(:one)) # the session from setup has been idle for years by 2030, so it has expired
      callout = Incident.create!(occurred_at: Time.zone.local(2030, 3, 1), compensation: 1)
      callout.incident_participations.create!(user: users(:two), vehicle: @vehicle)
      Vehicle.create!(name: "Vandtender")

      get vehicles_url
      assert_select "##{ActionView::RecordIdentifier.dom_id(@vehicle)}", /1 udrykning i 2030/
      assert_select "##{ActionView::RecordIdentifier.dom_id(Vehicle.find_by!(name: "Vandtender"))} span", "Ny"
    end
  end

  test "a bad number plate is not saved, a custom one is" do
    patch vehicle_url(@vehicle), params: { vehicle: { plate: "AB 12 3456" } }
    assert_response :unprocessable_entity
    assert_select "#error_explanation li", "Nummerplade skal være 2 til 7 bogstaver og tal, f.eks. AB 12 345"
    assert_equal "AB 12 345", @vehicle.reload.plate

    patch vehicle_url(@vehicle), params: { vehicle: { plate: "cd67890" } }
    assert_equal "CD 67 890", @vehicle.reload.plate

    patch vehicle_url(@vehicle), params: { vehicle: { plate: "brand 1" } }
    assert_equal "BRAND 1", @vehicle.reload.plate
  end
end
