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

  # The card beside a drill's details: the calendar links for a coming drill, more of the same type for a held one.

  test "a coming drill has the calendar links in their own card, with how long until it" do
    travel_to Time.zone.local(2030, 3, 10, 12) do
      drill = Drill.create!(title: "Røgdykning", drill_type: "smoke_diving", location: "Øvelsestårnet",
                            held_at: Time.zone.local(2030, 3, 13, 18, 30), end_time: "21:00")
      sign_in_as(users(:two))
      get drill_url(drill)
      assert_select "p", /om 3 dage/
      assert_select "details", 0, "no dropdown any more"
      assert_select "section#kalender" do
        assert_select "h2", "Tilføj til kalender"
        assert_select "a[target=_blank]", 3
        assert_select "a[href^='https://calendar.google.com/calendar/render']", /Google Kalender.*åbner i browseren/m
        assert_select "a[href^='https://outlook.live.com/']", /Outlook – personlig.*outlook\.com/m
        assert_select "a[href^='https://outlook.office.com/']", /Outlook – arbejde.*Microsoft 365/m
        assert_select "svg", 3
      end
      assert_select "section#flere", 0
    end
  end

  test "a held drill shows the other drills of the same type instead of the calendar" do
    earlier = Drill.create!(title: "Røgdykning, bevidstløs", drill_type: "smoke_diving", held_at: 3.weeks.ago)
    Drill.create!(title: "Førstehjælp", drill_type: "first_aid", held_at: 2.weeks.ago)
    drill = Drill.create!(title: "Røgdykning i lejlighed", drill_type: "smoke_diving", held_at: 1.week.ago)
    sign_in_as(users(:two))

    get drill_url(drill)
    assert_select "section#kalender", 0
    assert_select "section#flere" do
      assert_select "h2", "Flere røgdyk"
      assert_select "a[href=?]", drill_path(earlier), /Røgdykning, bevidstløs/
      assert_select "a", text: /Førstehjælp/, count: 0
    end

    get drill_url(earlier)
    assert_select "section#flere a[href=?]", drill_path(drill)
  end

  test "a held drill with no others of its type says so" do
    drill = Drill.create!(title: "Holdøvelse", drill_type: "team", held_at: 1.week.ago) # no fixture drill is a Holdøvelse
    sign_in_as(users(:two))
    get drill_url(drill)
    assert_select "section#flere p", "Der er ingen andre øvelser af samme type endnu."
  end
end
