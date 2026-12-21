require "test_helper"

# Hold: admin only. users(:one) Alice is the admin, users(:two) Bob a member.
class TeamsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:one)
    @bob = users(:two)
    @carl = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader)
    @hold1 = Team.create!(name: "Hold 1", color: "red", member_ids: [ @carl.id, @bob.id ])
    sign_in_as(@admin)
  end

  test "only admins can see Hold, and only admins have it in the sidebar" do
    get teams_url
    assert_response :success
    assert_select "aside a[href=?]", teams_path, text: "Hold"

    sign_in_as(@carl) # a team leader is not an admin
    get teams_url
    assert_redirected_to root_url
    get root_url
    assert_select "aside a[href=?]", teams_path, count: 0
  end

  test "the list shows each team's leader, members and this year's call-outs" do
    travel_to Time.zone.local(2030, 6, 1) do
      sign_in_as(@admin) # the session from setup has been idle for years by 2030, so it has expired
      callout = Incident.create!(occurred_at: Time.zone.local(2030, 3, 1), compensation: 3)
      callout.assign_crew({ @bob.id.to_s => "not_deployed" }, @carl.id)
      callout.save!

      get teams_url
      assert_select "##{ActionView::RecordIdentifier.dom_id(@hold1)}" do
        assert_select "h2", "Hold 1"
        assert_select "b", "Carl Holm"
        assert_select "a b", "Bob"
        # Carl 3 hours as leader, Bob 2 as Ej indsat. The only call-out this year, so 100 %.
        assert_select "div.rounded-xl", /Udrykninger\s*1\s*100 % af årets 1/
        assert_select "div.rounded-xl", /Timer\s*5\s*i 2030/
      end
      assert_select ".team-grid[data-teams=?]", Team.count.to_s # how many side by side, see .team-grid in application.css
      assert_select "section h2", "Uden hold"
    end
  end

  test "a team keeps its call-outs and hours when someone changes team, on Hold and Scoretavle" do
    hold2 = Team.create!(name: "Hold 2", color: "sky")
    travel_to Time.zone.local(2030, 6, 1) do
      sign_in_as(@admin)
      callout = Incident.create!(occurred_at: Time.zone.local(2030, 3, 1), compensation: 3)
      callout.assign_crew({ @bob.id.to_s => "deployed" }, @carl.id)
      callout.save!
      @bob.update!(team: hold2)

      get teams_url
      assert_select "##{ActionView::RecordIdentifier.dom_id(@hold1)} div.rounded-xl", /Timer\s*6\s*i 2030/, "Bob's 3 hours stay on Hold 1"
      assert_select "##{ActionView::RecordIdentifier.dom_id(hold2)} div.rounded-xl", /Timer\s*0\s*i 2030/

      teams = Scoreboard.new(Time.zone.local(2030).all_year).teams.to_h { |t| [ t[:team].name, t.values_at(:size, :incidents, :hours) ] }
      assert_equal({ "Hold 1" => [ 1, 2, 6 ], "Hold 2" => [ 1, 0, 0 ] }, teams, "sizes are who is on the team now")

      # Bob's next call-out counts for his new team.
      later = Incident.create!(occurred_at: Time.zone.local(2030, 4, 1), compensation: 4)
      later.assign_crew({ @bob.id.to_s => "deployed" }, @carl.id)
      later.save!
      assert_equal [ 1, 4 ], Scoreboard.new(Time.zone.local(2030).all_year).teams.find { |t| t[:team] == hold2 }.values_at(:incidents, :hours)
    end
  end

  test "create a team with a color and members" do
    dina = User.create!(name: "Dina Lund", email: "dina@example.com", password: "secret123", role: :team_leader)
    assert_difference("Team.count", 1) do
      post teams_url, params: { team: { name: "Hold 2", color: "teal", member_ids: [ "", @bob.id, dina.id ] } }
    end
    hold2 = Team.find_by!(name: "Hold 2")
    assert_redirected_to teams_url
    assert_equal "Hold 2 er oprettet.", flash[:notice]
    assert_equal "teal", hold2.color
    assert_equal [ "Bob", "Dina Lund" ], hold2.users.order(:name).pluck(:name), "Bob moved from Hold 1"
    assert_equal [ dina ], hold2.leaders
  end

  test "a team can have several leaders, and the card lists them all" do
    dina = User.create!(name: "Dina Lund", email: "dina@example.com", password: "secret123", role: :team_leader)
    @hold1.update!(member_ids: [ @carl.id, dina.id, @bob.id ])

    get teams_url
    assert_select "##{ActionView::RecordIdentifier.dom_id(@hold1)}" do
      assert_select "small", "Holdledere"
      assert_select "a b", text: "Carl Holm"
      assert_select "a b", text: "Dina Lund"
    end
  end

  test "a bad team shows the form again with the errors" do
    post teams_url, params: { team: { name: "hold 1", color: "red" } }
    assert_response :unprocessable_entity
    assert_select "#error_explanation li", /er allerede navnet på et andet hold/
  end

  test "update keeps the members when they aren't sent, and removes them when the list is sent empty" do
    patch team_url(@hold1), params: { team: { name: "Hold Et" } }
    assert_equal "Hold Et", @hold1.reload.name
    assert_includes @hold1.users, @bob

    patch team_url(@hold1), params: { team: { member_ids: [ "" ] } }
    assert_empty @hold1.reload.users, "team leaders can be taken off the team too"
  end

  test "the edit form lists the members and the people who can be added" do
    get edit_team_url(@hold1)
    assert_select "[data-team-members-target='row'][data-user-id='#{@bob.id}']"
    assert_select "[data-team-members-target='row'][data-user-id='#{@carl.id}'] small:not([hidden])", "Holdleder"
    assert_select "select[name='team[leader_id]']", 0, "no leader dropdown: leaders come from the Holdleder role"
    assert_select "input[type=radio][name='team[color]'][value='red'][checked]"
    assert_select "button[disabled]", text: "Slet hold"
  end

  test "a team with members is not deleted; an empty one is" do
    assert_no_difference("Team.count") { delete team_url(@hold1) }
    assert_redirected_to edit_team_url(@hold1)

    empty = Team.create!(name: "Hold 3", color: "sky")
    assert_difference("Team.count", -1) { delete team_url(empty) }
    assert_equal "Hold 3 er slettet.", flash[:notice]
  end

  test "people's teams show on Mandskab and in the crew picker" do
    get users_url
    assert_select "span", "Hold 1"

    get new_incident_url
    assert_select "[data-crew-target='team'] span", /Hold 1/
  end
end
