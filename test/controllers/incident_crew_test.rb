require "test_helper"

# The crew on a call-out: who was there, what they did (Indsat, Ej indsat), who was team leader,
# and who sat in which vehicle and drove it.
# users(:one) Alice is the admin account, users(:two) Bob is a member.
class IncidentCrewTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:one)
    @bob = users(:two)
    hold1 = Team.create!(name: "Hold 1", color: "red")
    hold2 = Team.create!(name: "Hold 2", color: "sky")
    @carl = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader, team: hold1)
    @dina = User.create!(name: "Dina Lund", email: "dina@example.com", password: "secret123", role: :team_leader, team: hold2)
  end

  def callout_params(crew = {}, **extra)
    { incident: { occurred_at: Time.zone.local(2030, 3, 1, 10), compensation: 3, crew: { "0" => "" }.merge(crew) }.merge(extra) }
  end

  def roles(incident)
    incident.incident_participations.reload.to_h { [ _1.user.name, _1.role ] }
  end

  test "a team leader who creates a call-out is its team leader" do
    sign_in_as(@carl)
    post incidents_url, params: callout_params({ @bob.id.to_s => "deployed", @dina.id.to_s => "not_deployed" })
    callout = Incident.order(:created_at).last
    assert_redirected_to incident_url(callout)
    assert_equal({ "Carl Holm" => "leader", "Bob" => "deployed", "Dina Lund" => "not_deployed" }, roles(callout))
  end

  test "a team leader can't make someone else the leader" do
    sign_in_as(@carl)
    post incidents_url, params: callout_params(leader_id: @dina.id)
    assert_equal({ "Carl Holm" => "leader" }, roles(Incident.order(:created_at).last))
  end

  test "the admin picks the team leader and is never on the call-out" do
    sign_in_as(@admin)
    post incidents_url, params: callout_params({ @admin.id.to_s => "deployed", @bob.id.to_s => "deployed" }, leader_id: @dina.id)
    assert_equal({ "Dina Lund" => "leader", "Bob" => "deployed" }, roles(Incident.order(:created_at).last))
  end

  test "the admin must pick a team leader" do
    sign_in_as(@admin)
    assert_no_difference("Incident.count") do
      post incidents_url, params: callout_params({ @bob.id.to_s => "deployed" })
    end
    assert_response :unprocessable_entity
    assert_select "#error_explanation li", "Vælg hvem der var holdleder"
  end

  test "the admin can only pick someone with the team leader role" do
    sign_in_as(@admin)
    post incidents_url, params: callout_params(leader_id: @bob.id)
    assert_response :unprocessable_entity
    assert_select "#error_explanation li", "Bob er ikke holdleder"
  end

  test "the admin changes the leader and the old one stays as Indsat" do
    callout = Incident.new(occurred_at: Time.zone.local(2030, 3, 1), compensation: 3)
    callout.assign_crew({ @bob.id.to_s => "not_deployed" }, @carl.id)
    callout.save!

    sign_in_as(@admin)
    patch incident_url(callout), params: { incident: { crew: { "0" => "", @carl.id.to_s => "deployed", @bob.id.to_s => "not_deployed" }, leader_id: @dina.id } }
    assert_redirected_to incident_url(callout)
    assert_equal({ "Carl Holm" => "deployed", "Bob" => "not_deployed", "Dina Lund" => "leader" }, roles(callout))
    assert_equal "Udrykning #{callout.incident_number} er gemt.", flash[:notice]
  end

  test "another team leader editing keeps the original leader" do
    callout = Incident.new(occurred_at: Time.zone.local(2030, 3, 1), compensation: 3)
    callout.assign_crew({}, @carl.id)
    callout.save!

    sign_in_as(@dina)
    patch incident_url(callout), params: { incident: { crew: { "0" => "", @dina.id.to_s => "deployed" } } }
    assert_equal({ "Carl Holm" => "leader", "Dina Lund" => "deployed" }, roles(callout))
  end

  test "the new form: a team leader is on it from the start, the admin gets a leader dropdown" do
    sign_in_as(@carl)
    get new_incident_url
    assert_select "form[data-crew-leader-value='#{@carl.id}']"
    assert_select "select[name='incident[leader_id]']", 0
    assert_select "small", "· opretter"

    sign_in_as(@admin)
    get new_incident_url
    assert_select "select[name='incident[leader_id]'] option", text: /Carl Holm/
    assert_select "select[name='incident[leader_id]'] option", text: /Bob/, count: 0
    assert_select "button[data-user-id='#{@admin.id}']", 0 # the admin account isn't in the list
  end

  test "the call-out page shows each person's role and hours" do
    callout = Incident.new(occurred_at: Time.zone.local(2030, 3, 1), compensation: 3)
    callout.assign_crew({ @bob.id.to_s => "not_deployed", @dina.id.to_s => "deployed" }, @carl.id)
    callout.save!

    sign_in_as(@bob)
    get incident_url(callout)
    leader, bob = callout.incident_participations.find_by(role: :leader), callout.incident_participations.find_by(user: @bob)
    assert_select "##{ActionView::RecordIdentifier.dom_id(leader)}", /Carl Holm\s+Hold 1\s+Holdleder\s+3 timer/
    assert_select "##{ActionView::RecordIdentifier.dom_id(bob)}", /Ej indsat\s+2 timer/
    assert_select "b", "8 timer i alt"
    assert_select "span", /1 holdleder · 1 indsat · 0 chauffører · 1 ej indsat/
  end

  test "on the scoreboard ej indsat counts as a call-out with 2 hours" do
    travel_to Time.zone.local(2030, 6, 1) do
      callout = Incident.new(occurred_at: Time.zone.local(2030, 3, 1), compensation: 5)
      callout.assign_crew({ @bob.id.to_s => "not_deployed" }, @carl.id)
      callout.save!

      sign_in_as(@bob)
      get scoreboard_url(sorter: "timer")
      assert_select "section", /Din placering\s+2\./ # Carl has 5 hours, Bob 2
      scores = controller.instance_variable_get(:@scores).to_h { [ _1[:user].name, [ _1[:incidents], _1[:hours] ] ] }
      assert_equal [ 1, 2 ], scores["Bob"]
      assert_equal [ 1, 5 ], scores["Carl Holm"]
    end
  end

  # Vehicles: who sat where. Seat 0 is the driver's seat, 1 the passenger seat (the holdleder's), 2 and up behind.
  # Carl is the holdleder on these call-outs.

  def autosproejte = @autosproejte ||= Vehicle.create!(name: "Autosprøjte", seats: 6, callsign: "Vejle 1-1")
  def vandtender = @vandtender ||= Vehicle.create!(name: "Vandtender", seats: 2)
  def seats(incident) = incident.incident_participations.reload.to_h { [ _1.user.name, [ _1.vehicle&.name, _1.seat, _1.drove ] ] }

  def seated(incident, places)
    incident.assign_crew(places.keys.reject { _1 == @carl }.to_h { [ _1.id.to_s, "deployed" ] }, @carl.id,
                         vehicles: places.to_h { |user, (vehicle, _)| [ user.id, vehicle.id ] },
                         seats: places.to_h { |user, (_, seat)| [ user.id, seat ] })
    incident.save!
    incident
  end

  def new_callout = Incident.new(occurred_at: Time.zone.local(2030, 3, 1), compensation: 3)

  test "people are saved on the seats they sat in, and whoever sat in seat 0 drove" do
    sign_in_as(@carl)
    post incidents_url, params: callout_params({ @bob.id.to_s => "deployed", @dina.id.to_s => "deployed" },
                                               vehicles: { "0" => "", @carl.id.to_s => autosproejte.id, @bob.id.to_s => autosproejte.id, @dina.id.to_s => vandtender.id },
                                               seats: { @carl.id.to_s => "1", @bob.id.to_s => "0", @dina.id.to_s => "0" })
    callout = Incident.order(:created_at).last
    assert_equal({ "Carl Holm" => [ "Autosprøjte", 1, false ], "Bob" => [ "Autosprøjte", 0, true ], "Dina Lund" => [ "Vandtender", 0, true ] }, seats(callout))

    get incident_url(callout)
    assert_select "##{ActionView::RecordIdentifier.dom_id(autosproejte, :incident)}", /Autosprøjte\s+Vejle 1-1.*Chauffør.*Bob.*Holdleder.*Carl Holm/m
    assert_select "##{ActionView::RecordIdentifier.dom_id(vandtender, :incident)}", /Chauffør.*Dina Lund/m
    # How full each vehicle was, drawn like the truck: Forrest, and the seats nobody sat in as Tom plads.
    assert_select "##{ActionView::RecordIdentifier.dom_id(autosproejte, :incident)}" do
      assert_select "span", "2/6 pladser"
      assert_select "span", text: "Tom plads", count: 4
      assert_select "div", text: "Forrest", count: 1
    end
    assert_select "##{ActionView::RecordIdentifier.dom_id(vandtender, :incident)} span", text: "Tom plads", count: 1
    assert_select "span", /1 holdleder · 2 indsat · 2 chauffører · 0 ej indsat/
    assert_select "b", "9 timer i alt", "drivers get the same hours"
  end

  test "the call-out page names the seats: a holdleder who drove, and numbers behind" do
    callout = seated(new_callout, { @carl => [ autosproejte, 0 ], @bob => [ autosproejte, 1 ], @dina => [ autosproejte, 3 ] })
    sign_in_as(@carl)
    get incident_url(callout)
    assert_select "##{ActionView::RecordIdentifier.dom_id(autosproejte, :incident)}", /Chauffør \/ Holdleder.*Carl Holm.*Plads 1.*Bob.*Plads 3.*Dina Lund/m
  end

  test "two people can't sit on the same seat" do
    sign_in_as(@carl)
    assert_no_difference("Incident.count") do
      post incidents_url, params: callout_params({ @bob.id.to_s => "deployed" },
                                                 vehicles: { @carl.id.to_s => autosproejte.id, @bob.id.to_s => autosproejte.id },
                                                 seats: { @carl.id.to_s => "0", @bob.id.to_s => "0" })
    end
    assert_select "#error_explanation li", "To personer sidder på samme plads i Autosprøjte"
  end

  test "everyone in a vehicle needs a seat that the vehicle has" do
    sign_in_as(@carl)
    post incidents_url, params: callout_params({ @bob.id.to_s => "deployed", @dina.id.to_s => "deployed" },
                                               vehicles: { @carl.id.to_s => vandtender.id, @bob.id.to_s => vandtender.id, @dina.id.to_s => autosproejte.id },
                                               seats: { @carl.id.to_s => "1", @bob.id.to_s => "2" })
    assert_response :unprocessable_entity
    assert_select "#error_explanation li", "Vælg en plads til alle i Vandtender (den har 2 pladser)"
    assert_select "#error_explanation li", "Vælg en plads til alle i Autosprøjte (den har 6 pladser)"
  end

  test "the holdleder is moved to the passenger seat when put further back" do
    callout = seated(new_callout, { @bob => [ autosproejte, 0 ], @dina => [ autosproejte, 1 ], @carl => [ autosproejte, 4 ] })
    assert_equal({ "Bob" => [ "Autosprøjte", 0, true ], "Dina Lund" => [ "Autosprøjte", 4, false ], "Carl Holm" => [ "Autosprøjte", 1, false ] }, seats(callout))
  end

  test "Ej indsat can't sit in a vehicle" do
    sign_in_as(@carl)
    post incidents_url, params: callout_params({ @bob.id.to_s => "not_deployed", @dina.id.to_s => "deployed" },
                                               vehicles: { @bob.id.to_s => autosproejte.id }, seats: { @bob.id.to_s => "0" })
    assert_equal({ "Carl Holm" => [ nil, nil, false ], "Bob" => [ nil, nil, false ], "Dina Lund" => [ nil, nil, false ] }, seats(Incident.order(:created_at).last))
  end

  test "a vehicle in the workshop can't be put on a call-out" do
    autosproejte.workshop!
    sign_in_as(@carl)
    post incidents_url, params: callout_params({}, vehicles: { @carl.id.to_s => autosproejte.id }, seats: { @carl.id.to_s => "0" })
    assert_response :unprocessable_entity
    assert_select "#error_explanation li", "Autosprøjte er på værksted og kan ikke vælges"
  end

  test "people can swap seats, also the driver's seat and between vehicles (the old seats are emptied first)" do
    callout = seated(new_callout, { @bob => [ autosproejte, 0 ], @carl => [ autosproejte, 1 ], @dina => [ vandtender, 0 ] })

    sign_in_as(@carl)
    patch incident_url(callout), params: { incident: { crew: { "0" => "", @bob.id.to_s => "deployed", @dina.id.to_s => "deployed" },
                                                       vehicles: { "0" => "", @carl.id.to_s => autosproejte.id, @bob.id.to_s => vandtender.id, @dina.id.to_s => autosproejte.id },
                                                       seats: { @carl.id.to_s => "1", @bob.id.to_s => "0", @dina.id.to_s => "0" } } }
    assert_redirected_to incident_url(callout)
    assert_equal({ "Bob" => [ "Vandtender", 0, true ], "Carl Holm" => [ "Autosprøjte", 1, false ], "Dina Lund" => [ "Autosprøjte", 0, true ] }, seats(callout))

    patch incident_url(callout), params: { incident: { crew: { "0" => "", @bob.id.to_s => "deployed", @dina.id.to_s => "deployed" },
                                                       vehicles: { "0" => "", @carl.id.to_s => autosproejte.id, @bob.id.to_s => vandtender.id, @dina.id.to_s => autosproejte.id },
                                                       seats: { @carl.id.to_s => "0", @bob.id.to_s => "0", @dina.id.to_s => "1" } } }
    assert_equal({ "Bob" => [ "Vandtender", 0, true ], "Carl Holm" => [ "Autosprøjte", 0, true ], "Dina Lund" => [ "Autosprøjte", 1, false ] }, seats(callout))
  end

  test "the form sends the vehicles: step 3 has the vehicles in service and who sits where" do
    autosproejte
    Vehicle.create!(name: "Gammel bil", status: :workshop)
    callout = seated(new_callout, { @bob => [ autosproejte, 0 ] })

    sign_in_as(@carl)
    get edit_incident_url(callout)
    step = css_select("[data-controller='vehicle-seats']").first
    assert_equal [ "Autosprøjte" ], JSON.parse(step["data-vehicle-seats-vehicles-value"]).map { _1["name"] }, "the one in the workshop isn't offered"
    assert_equal({ @bob.id.to_s => { "vehicle" => autosproejte.id, "seat" => 0 } }, JSON.parse(step["data-vehicle-seats-seats-value"]))
    assert_select "select option", text: "Chauffør", count: 0
  end

  test "a call-out saved without step 3 keeps its vehicles" do
    callout = seated(new_callout, { @carl => [ autosproejte, 0 ] })

    sign_in_as(@carl)
    patch incident_url(callout), params: { incident: { address: "Ny vej 1" } }
    assert_equal({ "Carl Holm" => [ "Autosprøjte", 0, true ] }, seats(callout))
  end
end
