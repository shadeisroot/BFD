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

  test "coming and held drills are on one page, with the held ones under month headings" do
    get drills_url
    assert_select "section[aria-labelledby=kommende] article##{dom_id(@drill)}"
    assert_select "section[aria-labelledby=afholdte] article##{dom_id(drills(:two))}"
    month = drills(:two).held_at
    assert_select "section[aria-labelledby=afholdte] h3", "#{DrillsHelper::DANISH_MONTH_NAMES[month.month - 1]} #{month.year}"
  end

  test "a coming drill says how long until it, a held one how long it lasted, and the description shows" do
    drills(:two).update!(description: "Vi øver at lægge slange ud fra søen.\nTag waders med.")
    get drills_url
    assert_select "article##{dom_id(@drill)} span", "om 5 dage"
    assert_select "article##{dom_id(drills(:two))} span", "2½ timer"
    assert_select "article##{dom_id(drills(:two))} p", "Vi øver at lægge slange ud fra søen."
  end

  test "the year line counts this year's held drills, and a type button shows only that type" do
    travel_to Time.zone.local(2030, 6, 1, 12) do
      Drill.create!(title: "Røgdyk A", drill_type: "smoke_diving", held_at: Time.zone.local(2030, 3, 1, 18), end_time: "20:30")
      Drill.create!(title: "Vand B", drill_type: "water", held_at: Time.zone.local(2030, 4, 1, 18), end_time: "19:00")
      Drill.create!(title: "Røgdyk sidste år", drill_type: "smoke_diving", held_at: Time.zone.local(2029, 3, 1, 18), end_time: "20:00")
      sign_in_as(users(:one))

      get drills_url
      assert_select "p", /I 2030:\s*2\s*øvelser\s*·\s*3½ timer/
      assert_select "nav[aria-label='Vis type'] a[href=?]", drills_path(type: "smoke_diving"), /Røgdyk\s*1/

      get drills_url(type: "smoke_diving")
      assert_select "nav[aria-label='Vis type'] a[aria-current=page]", /Røgdyk/
      assert_select "article", text: /Vand B/, count: 0
      assert_select "article", /Røgdyk A/
      assert_select "article", /Røgdyk sidste år/
    end
  end

  test "held drills come 20 at a time, and the coming ones only on the first page" do
    25.times { |i| Drill.create!(title: "Gammel øvelse #{i}", drill_type: "team", held_at: (30 + i).days.ago) }
    get drills_url
    assert_select "section[aria-labelledby=afholdte] article", 20
    assert_select "h2", /Afholdte\s*·\s*26\s*·\s*viser 1–20/
    assert_select "nav.pagy"

    get drills_url(page: 2)
    assert_select "section[aria-labelledby=afholdte] article", 6
    assert_select "section[aria-labelledby=kommende]", 0
  end

  test "with nothing planned, Kommende says so" do
    @drill.update!(held_at: 1.day.ago, end_time: nil)
    get drills_url
    assert_select "section[aria-labelledby=kommende] p", /Der er ingen øvelser planlagt endnu/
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
        assert_select "a[href=?]:not([target])", drill_path(drill, format: :ics), /Apple Kalender.*iPhone og Mac/m
        assert_select "a.bg-red-600", 0
        assert_select "a[href^='https://calendar.google.com/calendar/render']", /Google Kalender.*Android og web/m
        assert_select "a[href^='https://outlook.live.com/']", /Outlook – personlig.*outlook\.com/m
        assert_select "a[href^='https://outlook.office.com/']", /Outlook – arbejde.*Microsoft 365/m
        assert_select "svg", 4
        assert_select "p", /Flyttes øvelsen senere/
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

  test "a phone gets its own calendar first" do
    drill = Drill.create!(title: "Røgdykning", drill_type: "smoke_diving", held_at: 3.days.from_now)
    iphone = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1"
    android = "Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Mobile Safari/537.36"

    get drill_url(drill), headers: { "User-Agent" => iphone }
    assert_select "#kalender a.bg-red-600[href=?]", drill_path(drill, format: :ics), /Apple Kalender/
    assert_select "#kalender a", 4

    get drill_url(drill), headers: { "User-Agent" => android }
    assert_select "#kalender a.bg-red-600[href^='https://calendar.google.com/']", /Google Kalender/
    assert_select "#kalender a[href=?]", drill_path(drill, format: :ics), /Anden kalender.*kalenderfil/m
  end

  test "everyone logged in can get a drill as a calendar file" do
    drill = Drill.create!(title: "Røgdykning", drill_type: "smoke_diving", held_at: Time.zone.local(2030, 3, 13, 18, 30), end_time: "21:00")
    sign_in_as(users(:two))
    get drill_url(drill, format: :ics)
    assert_response :success
    assert_equal "text/calendar", response.media_type
    assert_match(/\Ainline; filename="oevelse-2030-03-13\.ics"/, response.headers["Content-Disposition"])
    assert_includes response.body, "URL:#{drill_url(drill)}\r\n"

    sign_out
    get drill_url(drill, format: :ics)
    assert_redirected_to new_session_url
  end
end
