require "test_helper"

# The crew on a call-out: who was there, what they did (Indsat, Chauffør, Ej indsat) and who was team leader.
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
    post incidents_url, params: callout_params({ @bob.id.to_s => "driver", @dina.id.to_s => "not_deployed" })
    callout = Incident.order(:created_at).last
    assert_redirected_to incident_url(callout)
    assert_equal({ "Carl Holm" => "leader", "Bob" => "driver", "Dina Lund" => "not_deployed" }, roles(callout))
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
    callout.assign_crew({ @bob.id.to_s => "driver" }, @carl.id)
    callout.save!

    sign_in_as(@admin)
    patch incident_url(callout), params: { incident: { crew: { "0" => "", @carl.id.to_s => "deployed", @bob.id.to_s => "driver" }, leader_id: @dina.id } }
    assert_redirected_to incident_url(callout)
    assert_equal({ "Carl Holm" => "deployed", "Bob" => "driver", "Dina Lund" => "leader" }, roles(callout))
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
    callout.assign_crew({ @bob.id.to_s => "not_deployed", @dina.id.to_s => "driver" }, @carl.id)
    callout.save!

    sign_in_as(@bob)
    get incident_url(callout)
    leader, bob = callout.incident_participations.find_by(role: :leader), callout.incident_participations.find_by(user: @bob)
    assert_select "##{ActionView::RecordIdentifier.dom_id(leader)}", /Carl Holm\s+Hold 1\s+Holdleder\s+3 timer/
    assert_select "##{ActionView::RecordIdentifier.dom_id(bob)}", /Ej indsat\s+2 timer/
    assert_select "b", "8 timer i alt"
    assert_select "span", /1 holdleder · 0 indsat · 1 chauffør · 1 ej indsat/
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

  # "Også chauffør": the team leader who also drove

  test "the team leader can also be marked as driver, and counts as one" do
    sign_in_as(@carl)
    post incidents_url, params: callout_params({ @bob.id.to_s => "deployed" }, leader_also_driver: "1")
    callout = Incident.order(:created_at).last
    leader = callout.incident_participations.find_by!(role: :leader)
    assert leader.also_driver?
    assert leader.drove?

    get incident_url(callout)
    assert_select "##{ActionView::RecordIdentifier.dom_id(leader)}", /Holdleder\s+Chauffør\s+3 timer/
    assert_select "span", /1 holdleder · 1 indsat · 1 chauffør · 0 ej indsat/
    assert_select "b", "6 timer i alt", "the hours don't change"
  end

  test "without the box ticked the team leader is not a driver" do
    sign_in_as(@carl)
    post incidents_url, params: callout_params({ @bob.id.to_s => "driver" }, leader_also_driver: "0")
    leader = Incident.order(:created_at).last.incident_participations.find_by!(role: :leader)
    assert_not leader.also_driver?
  end

  test "the form ticks the box for a leader who drove, and only the leader's box is on" do
    callout = Incident.new(occurred_at: Time.zone.local(2030, 3, 1), compensation: 3)
    callout.assign_crew({ @bob.id.to_s => "deployed" }, @carl.id, leader_also_driver: "1")
    callout.save!

    sign_in_as(@carl)
    get edit_incident_url(callout)
    assert_select "input[type=checkbox][name='incident[leader_also_driver]'][checked]:not([disabled])", 1
    assert_select "input[type=checkbox][name='incident[leader_also_driver]'][disabled]", minimum: 1
  end

  test "when the admin picks another leader, the old leader is no longer marked as driver" do
    callout = Incident.new(occurred_at: Time.zone.local(2030, 3, 1), compensation: 3)
    callout.assign_crew({}, @carl.id, leader_also_driver: "1")
    callout.save!

    sign_in_as(@admin)
    patch incident_url(callout), params: { incident: { crew: { "0" => "", @carl.id.to_s => "deployed" }, leader_id: @dina.id, leader_also_driver: "0" } }
    carl = callout.incident_participations.find_by!(user: @carl)
    assert carl.deployed?
    assert_not carl.also_driver?
  end
end
