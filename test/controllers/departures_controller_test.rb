require "test_helper"

# Fratrådt: someone leaves, and maybe comes back (User::Departure).
# Mette is a team leader on Hold 1 with a call-out (as holdleder, 8 hours), Andre timer (3), a drill on its day (3) and one on another day (2).
class DeparturesControllerTest < ActionDispatch::IntegrationTest
  include ActionView::RecordIdentifier
  include ActiveJob::TestHelper

  setup do
    @admin = users(:one)
    @bob = users(:two)
    @hold = Team.create!(name: "Hold 1", color: "red")
    @mette = User.create!(name: "Mette Kjær", email: "mette@example.com", password: "secret123", role: :team_leader, team: @hold, start_date: 2.years.ago,
                          phone: "+4520000000", address: "Kirkevej 14", date_of_birth: "1980-01-01", radio_number: "2200", crew_number: "100",
                          password_chosen_at: 1.year.ago)
    # Everything happened this month or the month before, so it is on Løndata.
    @callout = Incident.new(occurred_at: 2.hours.ago, compensation: 8)
    @truck = Vehicle.create!(name: "Autosprøjte", seats: 6)
    @callout.assign_crew({ @bob.id => "deployed" }, @mette.id, vehicles: { @mette.id => @truck.id }, seats: { @mette.id => 1 })
    @callout.save!
    @entry = TimeEntry.create!(kind: "Møde", description: "Ledermøde", occurred_on: Date.current, created_by: @mette, people: { @mette.id => 3 })
    @taken = Drill.create!(title: "Røgdyk", drill_type: "water", held_at: 3.hours.ago, hours: 3)
    @moved = Drill.create!(title: "Pumpe", drill_type: "water", held_at: 5.hours.ago, hours: 2)
    @moved.attendances.new(user: @mette, status: :moved, held_at: 4.hours.ago).save!(validate: false)
    @coming = Drill.create!(title: "Frigørelse", drill_type: "extrication", held_at: 3.days.from_now, hours: 3, leader: @mette)
    @range = 1.year.ago..1.year.from_now
    sign_in_as(@admin)
  end

  def leave!
    post user_departure_url(@mette)
    assert_redirected_to user_url(@mette)
    @mette.reload
  end

  test "the box says what stays, what is deleted, and what to do first" do
    get new_user_departure_url(@mette)
    assert_select "dialog h2", "Marker Mette Kjær som fratrådt"
    assert_select "dialog p", /1 udrykning og alle tal/
    assert_select "#foerst li", /Hent løndata: .*timer i /
    assert_select "#foerst a[href=?]", edit_drill_path(@coming), "Frigørelse"

    get user_url(@mette)
    assert_select "a[data-turbo-frame=dialog][href=?]", new_user_departure_path(@mette), "Marker som fratrådt"
    assert_select "button", text: "Slet", count: 0
    # Without the target, the page wouldn't change after pressing the red button in the box.
    [ user_url(@mette), users_url ].each { |url| get url; assert_select "turbo-frame#dialog[target=_top]" }
  end

  test "the personal data is deleted, and only the name is left" do
    @mette.avatar.attach(io: StringIO.new("x"), filename: "m.png", content_type: "image/png")
    @mette.sessions.create!
    @mette.reset_password!
    perform_enqueued_jobs { leave! }

    assert_equal Date.current, @mette.left_on
    kept = %w[id name role left_on password_digest created_at updated_at must_change_password profile_pending remove_avatar]
    assert_empty @mette.attributes.except(*kept).compact
    assert_not @mette.avatar.attached?
    assert_empty @mette.sessions
    get user_url(@mette)
    assert_select "h2", "Personlige oplysninger er slettet"
    assert_no_match(/Kirkevej|mette@example|2200/, response.body)
  end

  test "all hours stay: on call-outs, Andre timer, drills and in Statistik" do
    hours = -> { [ :call_out_hours, :drill_hours, :other_hours ].map { |kind| Paycheck.new(User.find(@mette.id), @range).public_send(kind) } }
    statistics = -> { Statistics.new(Date.current.year).then { |s| [ s.hours ] } }
    team = -> { Scoreboard.new(@range).teams.find { |t| t[:team] == @hold }.slice(:incidents, :hours) }
    before = [ hours.(), statistics.(), team.() ]
    assert_equal 8, before.dig(0, 0)
    leave!
    assert_equal before, [ hours.(), statistics.(), team.() ]
  end

  test "the report still shows who it was, with (fratrådt) and the team they were on" do
    leave!
    get incident_url(@callout)
    assert_select "li b", "Mette Kjær (fratrådt)"
    assert_select "li small", "Hold 1"
    get drill_url(@taken)
    assert_select "#hvem b", "Mette Kjær (fratrådt)"
    assert_select "#hvem input[name=user_id][value=?]", @mette.id.to_s, 0
    get incidents_url
    assert_select "[title=?]", "Mette Kjær (fratrådt) · Holdleder"
  end

  test "gone from Løndata, Scoretavlen, Mandskab, Hold and everything you can pick from" do
    leave!
    [ scoreboard_url, users_url, teams_url, edit_team_url(@hold), new_time_entry_url, new_incident_url, new_drill_url, drill_url(@coming) ].each do |url|
      get url
      assert_response :success
      assert_no_match "Mette Kjær", css_select("main").to_s, url
    end
    get paycheck_url(aar: Date.current.year, maaned: Date.current.month)
    assert_select "#paycheck_user_#{@mette.id}", 0
    get paycheck_url(format: :csv, aar: Date.current.year, maaned: Date.current.month)
    assert_no_match "Mette Kjær", response.body.force_encoding("UTF-8")
    assert_nil @coming.reload.leader
  end

  test "they can't log in, also not with a one-time code" do
    code = @mette.reset_password!
    leave!
    sign_out
    [ "secret123", code, "" ].each do |password|
      [ "mette@example.com", "" ].each do |email|
        post session_url, params: { email: email, password: password }
        assert_redirected_to new_session_url
      end
    end
  end

  test "an old report with them on it can still be changed, but they can't be put on a new one" do
    leave!
    get edit_incident_url(@callout)
    assert_select "option[selected][value=?]", @mette.id.to_s, "Mette Kjær (fratrådt)"

    crew = { crew: { @bob.id => "not_deployed" }, leader_id: @mette.id, vehicles: { @mette.id => @truck.id }, seats: { @mette.id => 1 } }
    patch incident_url(@callout), params: { incident: { incident_description: "Rettet", **crew } }
    assert_redirected_to incident_url(@callout)
    assert_equal [ "Rettet", @mette ], [ @callout.reload.incident_description, @callout.leader.user ]

    assert_no_difference("Incident.count") do
      post incidents_url, params: { incident: { occurred_at: Time.current, compensation: 4, **crew } }
    end
    assert_no_difference("TimeEntry.count") do
      post time_entries_url, params: { time_entry: { kind: "Møde", occurred_on: Date.current, description: "x", people: { @mette.id => 2 } } }
    end
    patch time_entry_url(@entry), params: { time_entry: { description: "Møde", people: { @mette.id => 4 } } }
    assert_equal 4, @entry.reload.total_hours
  end

  test "admin finds them under Fratrådte, others don't" do
    leave!
    get users_url(vis: "fratraadte")
    assert_select "##{dom_id(@mette)}", /Mette Kjær\s+Fratrådt.*1 udrykning/m
    assert_select "a[href=?]", new_user_return_path(@mette), "Genaktivér"

    sign_in_as(@bob)
    get users_url(vis: "fratraadte")
    assert_no_match "Mette Kjær", response.body
  end

  test "coming back: a new email and a one-time code, and the old hours are still theirs" do
    leave!
    before = Paycheck.new(@mette, @range).hours
    get new_user_return_url(@mette)
    assert_select "dialog input[type=email]"

    post user_return_url(@mette), params: { user: { email: "bob@example.com" } }
    assert_response :unprocessable_entity
    assert_select "#email_error"
    assert @mette.reload.left?

    post user_return_url(@mette), params: { user: { email: "ny@example.com" } }
    code = flash[:reset_code]
    follow_redirect!
    assert_select "h2", "Mette Kjær er genaktiveret"
    @mette.reload
    assert_equal [ nil, "ny@example.com", Date.current, true ], [ @mette.left_on, @mette.email, @mette.start_date, @mette.profile_pending? ]
    assert_equal before, Paycheck.new(@mette, @range).hours

    sign_out
    post session_url, params: { email: "ny@example.com", password: code }
    assert_redirected_to edit_password_change_url
  end

  test "only admin, not on their own account, and only once" do
    [ @bob, @mette ].each do |user|
      sign_in_as(user)
      post user_departure_url(@bob)
      assert_not @bob.reload.left?
      get new_user_return_url(@bob)
      assert_redirected_to root_url
    end
    sign_in_as(@admin)
    post user_departure_url(@admin)
    assert_not @admin.reload.left?

    leave!
    post user_departure_url(@mette)
    assert_response :not_found
    post user_password_reset_url(@mette)
    assert_response :not_found
    get edit_user_url(@mette)
    assert_redirected_to user_url(@mette)
  end

  test "a report without a holdleder: whoever edits it picks one, instead of becoming it" do
    carl = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader)
    @callout.incident_participations.find_by!(user: @mette).delete
    sign_in_as(carl)
    get edit_incident_url(@callout)
    assert_select "select[name=?]", "incident[leader_id]"

    patch incident_url(@callout), params: { incident: { crew: { @bob.id => "deployed" }, leader_id: "" } }
    assert_response :unprocessable_entity
    assert_select "#error_explanation", /Vælg hvem der var holdleder/
    patch incident_url(@callout), params: { incident: { crew: { @bob.id => "deployed" }, leader_id: @mette.id } }
    assert_equal @mette, @callout.reload.leader.user

    # With a holdleder it stays who it was, whatever is sent.
    patch incident_url(@callout), params: { incident: { crew: { @bob.id => "deployed" }, leader_id: carl.id } }
    assert_equal @mette, Incident.find(@callout.id).leader.user
  end
end
