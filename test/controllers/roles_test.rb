require "test_helper"

# Checks what each role may do. users(:one) is an admin, users(:two) is a member,
# and the team leader is users(:two) with its role changed in the test.
class RolesTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:one)
    @member = users(:two)
  end

  def new_incident_params
    { incident: { incident_number: "999", compensation: 2 } }
  end

  def new_drill_params
    { drill: { title: "Røgdyk", drill_type: "smoke_diving", held_at: 3.days.from_now } }
  end

  def new_user_params
    { user: { name: "Ny Person", email: "ny@example.com", password: "secret123", password_confirmation: "secret123" } }
  end

  # Members

  test "member can read everything" do
    sign_in_as(@member)
    [ users_url, user_url(@admin), incidents_url, incident_url(incidents(:one)), drills_url, drill_url(drills(:one)) ].each do |url|
      get url
      assert_response :success, "member could not open #{url}"
    end
  end

  test "member cannot create incidents, drills or users" do
    sign_in_as(@member)
    assert_no_difference([ "Incident.count", "Drill.count", "User.count" ]) do
      post incidents_url, params: new_incident_params
      post drills_url, params: new_drill_params
      post users_url, params: new_user_params
    end
    assert_equal "Det har du ikke adgang til.", flash[:alert]
  end

  test "member cannot open edit pages" do
    sign_in_as(@member)
    [ edit_incident_url(incidents(:one)), edit_drill_url(drills(:one)), edit_user_url(@admin), new_user_url ].each do |url|
      get url
      assert_response :redirect, "member could open #{url}"
    end
  end

  test "member cannot delete" do
    sign_in_as(@member)
    assert_no_difference([ "Incident.count", "Drill.count", "User.count" ]) do
      delete incident_url(incidents(:one))
      delete drill_url(drills(:one))
      delete user_url(@admin)
    end
  end

  test "member cannot register attendance" do
    sign_in_as(@member)
    get edit_drill_attendance_url(drills(:two))
    assert_response :redirect
    assert_no_difference("DrillParticipation.count") do
      patch drill_attendance_url(drills(:two)), params: { drill: { user_ids: [ @member.id, @admin.id ] } }
    end
  end

  test "member does not see the attendance button" do
    sign_in_as(@member)
    get drill_url(drills(:two))
    assert_select "a[href=?]", edit_drill_attendance_path(drills(:two)), count: 0
  end

  test "member does not see new or edit buttons" do
    sign_in_as(@member)
    get incidents_url
    assert_select "a[href=?]", new_incident_path, count: 0
    get drills_url
    assert_select "a[href=?]", new_drill_path, count: 0
    get users_url
    assert_select "a[href=?]", new_user_path, count: 0
  end

  # Team leaders

  test "team leader can create incidents and drills" do
    @member.team_leader!
    sign_in_as(@member)
    assert_difference([ "Incident.count", "Drill.count" ], 1) do
      post incidents_url, params: new_incident_params
      post drills_url, params: new_drill_params
    end
  end

  test "team leader cannot create or edit users" do
    @member.team_leader!
    sign_in_as(@member)
    assert_no_difference("User.count") do
      post users_url, params: new_user_params
    end
    patch user_url(@admin), params: { user: { name: "Hacket" } }
    assert_not_equal "Hacket", @admin.reload.name
  end

  # Admins

  test "admin can create a user with a role" do
    sign_in_as(@admin)
    assert_difference("User.count", 1) do
      post users_url, params: { user: new_user_params[:user].merge(role: "team_leader") }
    end
    assert User.find_by(email: "ny@example.com").team_leader?
  end

  test "admin can change someone else's role" do
    sign_in_as(@admin)
    patch user_url(@member), params: { user: { role: "admin" } }
    assert @member.reload.admin?
  end

  test "nobody can change their own role" do
    sign_in_as(@admin)
    patch user_url(@admin), params: { user: { role: "member", name: "Alice B" } }
    assert @admin.reload.admin?, "admin lost their own admin role"
    assert_equal "Alice B", @admin.name, "the rest of the form should still save"
  end
end
