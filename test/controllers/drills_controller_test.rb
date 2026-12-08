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

  test "drill page shows when and where" do
    get drill_url(@drill)
    assert_select "h1", @drill.title
    assert_select "dd", @drill.location
  end

  test "the next drill is marked first on the list" do
    get drills_url
    assert_select "#drills article:first-child##{dom_id(@drill)}"
  end

  test "should get edit" do
    get edit_drill_url(@drill)
    assert_response :success
  end

  test "should update drill" do
    patch drill_url(@drill), params: { drill: { title: "Ny titel", location: "Øvelsestårnet" } }
    assert_redirected_to drills_url
    assert_equal "Ny titel", @drill.reload.title
    assert_equal "Øvelsestårnet", @drill.location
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

  test "a drill tile is a link to the drill" do
    drill = Drill.create!(title: "Røgdykning", drill_type: "smoke_diving", held_at: 2.days.from_now, ends_at: 2.days.from_now + 2.hours)
    get drills_url
    assert_select "article##{ActionView::RecordIdentifier.dom_id(drill)}.relative a[href=?][class*='after:inset-0']", drill_path(drill), "Røgdykning"
  end
end
