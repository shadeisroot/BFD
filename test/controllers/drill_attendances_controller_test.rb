require "test_helper"

class DrillAttendancesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @drill = drills(:two) # a past drill; Bob (users(:two)) was there in the fixtures
    @leader = users(:two)
    @leader.team_leader!
    sign_in_as(@leader)
  end

  test "team leader sees the picker with who was there ticked off" do
    get edit_drill_attendance_url(@drill)
    assert_response :success
    assert_select "h2", "Hvem var der?"
    assert_select "input[type=checkbox][value=?][checked]", @leader.id.to_s
    assert_select "input[type=checkbox][value=?]:not([checked])", users(:one).id.to_s
  end

  test "team leader can add and remove people" do
    patch drill_attendance_url(@drill), params: { drill: { user_ids: [ "", users(:one).id ] } }
    assert_redirected_to drill_url(@drill)
    assert_equal [ users(:one).id ], @drill.reload.user_ids
  end

  test "saving with nobody ticked off clears the attendance" do
    patch drill_attendance_url(@drill), params: { drill: { user_ids: [ "" ] } }
    assert_empty @drill.reload.users
  end

  test "admin can register attendance too" do
    sign_in_as(users(:one))
    patch drill_attendance_url(@drill), params: { drill: { user_ids: [ users(:one).id, users(:two).id ] } }
    assert_equal 2, @drill.reload.users.count
  end
end
