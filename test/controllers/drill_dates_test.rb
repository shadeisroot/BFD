require "test_helper"

# Taking a drill on another day (MyDrillDatesController), and team leaders' fritaget and "Kom ikke" (DrillStatusesController).
# users(:one) Alice is admin, users(:two) Bob a member.
class DrillDatesTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2030, 3, 1, 12)
    @bob = users(:two)
    @leader = User.create!(name: "Mette Holm", email: "mette@example.com", password: "secret123", role: :team_leader, start_date: Date.new(2020, 1, 1))
    @drill = Drill.create!(title: "Røgdykning", drill_type: "smoke_diving", held_at: Time.zone.local(2030, 3, 14, 19), end_time: "21:30")
  end

  teardown { travel_back }

  test "a member writes their own date without approval, can change it and undo it" do
    sign_in_as(@bob)
    get drill_url(@drill)
    assert_select "#din-dato", /Du tager øvelsen torsdag 14\. marts.*3 timer/m
    assert_select "#din-dato a[href=?]", edit_drill_my_date_path(@drill), "Jeg kan ikke den dag"
    assert_select "#hvem", 0, "only team leaders see who takes it when"

    get edit_drill_my_date_url(@drill)
    assert_response :success
    patch drill_my_date_url(@drill), params: { drill_attendance: { held_at: "2030-03-21T18:00", location: "Vejle Brandstation", note: "Med Hold 3" } }
    assert_redirected_to drill_url(@drill)
    follow_redirect!
    assert_select "#din-dato", /torsdag 21\. marts kl\. 18:00.*Vejle Brandstation.*Note: Med Hold 3/m
    assert @drill.attendances.find_by(user: @bob).moved?

    delete drill_my_date_url(@drill)
    assert_nil @drill.attendances.find_by(user: @bob), "Jeg kan alligevel: back to the drill's day"
  end

  test "a date before today is refused" do
    sign_in_as(@bob)
    patch drill_my_date_url(@drill), params: { drill_attendance: { held_at: "2030-02-20T18:00" } }
    assert_response :unprocessable_content
    assert_select "#error_explanation", /Dato og tid kan ikke være før i dag/
  end

  test "a team leader moves their own date the same way" do
    sign_in_as(@leader)
    patch drill_my_date_url(@drill), params: { drill_attendance: { held_at: "2030-03-28T19:00" } }
    assert @drill.attendances.find_by(user: @leader).moved?
    get drill_url(@drill)
    assert_select "#din-dato", /torsdag 28\. marts/
    assert_select "#hvem", /Andre datoer.*Mette Holm.*torsdag 28\. marts/m
  end

  test "members can't set fritaget or Kom ikke" do
    sign_in_as(@bob)
    patch drill_status_url(@drill), params: { user_id: @bob.id, status: "exempt" }
    assert_nil @drill.attendances.find_by(user: @bob)
  end

  test "a team leader sets fritaget and takes it back; fritaget can't move the date" do
    sign_in_as(@leader)
    patch drill_status_url(@drill), params: { user_id: @bob.id, status: "exempt" }
    assert @drill.attendances.find_by(user: @bob).exempt?

    sign_in_as(@bob)
    get drill_url(@drill)
    assert_select "#din-dato", /Du er fritaget/
    get edit_drill_my_date_url(@drill)
    assert_redirected_to root_url

    sign_in_as(@leader)
    patch drill_status_url(@drill), params: { user_id: @bob.id, status: "undo" }
    assert_nil @drill.attendances.find_by(user: @bob)
  end

  test "Kom ikke only after the day; then the member must pick a new date, and is reminded on the Forside" do
    sign_in_as(@leader)
    patch drill_status_url(@drill), params: { user_id: @bob.id, status: "no_show" }
    assert_nil @drill.attendances.find_by(user: @bob), "the day hasn't come yet"

    travel_to Time.zone.local(2030, 3, 15, 12)
    sign_in_as(@leader) # a new login after two weeks
    get drill_url(@drill)
    assert_select "#hvem form[action=?] button", drill_status_path(@drill), /Kom ikke/
    patch drill_status_url(@drill), params: { user_id: @bob.id, status: "no_show" }
    assert @drill.attendances.find_by(user: @bob).no_show?

    sign_in_as(@bob)
    get root_url
    assert_select "#missed_drill_#{@drill.id}", /Du kom ikke til Røgdykning/
    get drill_url(@drill)
    assert_select "#din-dato", /Du kom ikke torsdag 14\. marts/
    patch drill_my_date_url(@drill), params: { drill_attendance: { held_at: "2030-03-20T19:00" } }
    assert @drill.attendances.find_by(user: @bob).moved?
    get root_url
    assert_select "#missed_drill_#{@drill.id}", 0
  end
end
