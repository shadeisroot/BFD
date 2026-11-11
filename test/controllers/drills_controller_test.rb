require "test_helper"

class DrillsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @drill = drills(:one)
    sign_in_as(users(:one))
  end

  test "should get index" do
    get drills_url
    assert_response :success
    assert_select "article##{dom_id(@drill)}"
  end

  test "index shows past drills on the afholdte tab" do
    get drills_url(vis: "afholdte")
    assert_response :success
    assert_select "article##{dom_id(drills(:two))}"
    assert_select "article##{dom_id(@drill)}", count: 0
  end

  test "should get new" do
    get new_drill_url
    assert_response :success
  end

  test "should create drill" do
    assert_difference("Drill.count") do
      post drills_url, params: { drill: { title: "Førstehjælp", drill_type: "first_aid", held_at: 3.days.from_now.change(hour: 18), end_time: "20:30", leader_id: users(:two).id } }
    end

    assert_redirected_to drills_url
    drill = Drill.last
    assert_equal "20:30", drill.ends_at.strftime("%H:%M")
    assert_equal drill.held_at.to_date, drill.ends_at.to_date
  end

  test "should not create drill without title and type" do
    assert_no_difference("Drill.count") do
      post drills_url, params: { drill: { title: "", held_at: 3.days.from_now } }
    end

    assert_response :unprocessable_content
  end

  test "should show drill" do
    get drill_url(@drill)
    assert_response :success
  end

  test "upcoming drill page shows sign-up and who is signed up" do
    get drill_url(@drill)
    assert_select "h2", "Tilmeldte"
    assert_select "button", "Tilmeldt ✓" # users(:one) is signed up in the fixtures
  end

  test "past drill page shows attendance read-only" do
    drill_participations(:two).update!(attended: true)
    get drill_url(drills(:two))
    assert_response :success
    assert_select "h2", "Fremmøde"
    assert_select "span", "Mødte op"
    assert_select "input[type=checkbox]", count: 0
  end

  test "should get edit" do
    get edit_drill_url(@drill)
    assert_response :success
  end

  test "should update drill" do
    patch drill_url(@drill), params: { drill: { title: "Ny titel", team_number: "2" } }
    assert_redirected_to drills_url
    assert_equal "Ny titel", @drill.reload.title
    assert_equal "2", @drill.team_number
  end

  test "should destroy drill" do
    assert_difference("Drill.count", -1) do
      delete drill_url(@drill)
    end

    assert_redirected_to drills_url
  end

  test "requires login" do
    sign_out
    get drills_url
    assert_redirected_to new_session_url
  end
end
