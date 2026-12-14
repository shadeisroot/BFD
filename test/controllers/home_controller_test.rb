require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    sign_in_as(users(:one))
    get root_url
    assert_response :success
  end

  test "inside the app: red emblem in the sidebar and the faint emblem in the background" do
    sign_in_as(users(:one))
    get root_url
    assert_select "aside img[src*='bfc-emblem-red']"
    assert_select "img.opacity-\\[0\\.045\\][src*='bfc-emblem']", 1
  end

  test "should require login" do
    get root_url
    assert_redirected_to new_session_url
  end

  test "a birthday today gets a big card at the top" do
    travel_to Time.zone.local(2026, 12, 1, 9) do
      users(:two).update!(date_of_birth: Date.new(1976, 12, 1))
      sign_in_as(users(:one))
      get root_url
      assert_select "section.border-red-600", /Bob\s+fylder 50 år i dag/
      assert_select "section.border-red-600", /Rund fødselsdag/
    end
  end

  test "your own birthday says tillykke to you" do
    travel_to Time.zone.local(2026, 12, 1, 9) do
      users(:two).update!(date_of_birth: Date.new(1990, 12, 1))
      sign_in_as(users(:two))
      get root_url
      assert_select "section.border-red-600", /Tillykke, Bob!\s+Du fylder 36 år i dag/
    end
  end

  test "a jubilæum today gets a big card too" do
    travel_to Time.zone.local(2026, 12, 1, 9) do
      users(:two).update!(start_date: Date.new(2001, 12, 1))
      sign_in_as(users(:one))
      get root_url
      assert_select "section.border-red-600", /Bob\s+har 25 års jubilæum i dag/
    end
  end

  test "no big card on a day without mærkedage" do
    travel_to Time.zone.local(2026, 12, 2, 9) do
      sign_in_as(users(:one))
      get root_url
      assert_select "section.border-red-600", count: 0
    end
  end

  test "the greeting uses your first name, and Ny udrykning only for those who can make one" do
    sign_in_as(users(:two))
    get root_url
    assert_select "h1", /, Bob/
    assert_select "a[href=?]", new_incident_path, count: 0

    sign_out
    sign_in_as(users(:one))
    get root_url
    assert_select "a[href=?]", new_incident_path
  end

  test "without images, only admins see where to add them" do
    sign_in_as(users(:one))
    get root_url
    assert_select "a[href=?]", slides_path, text: "Læg billeder på"

    sign_out
    sign_in_as(users(:two))
    get root_url
    assert_select "a", text: "Læg billeder på", count: 0
    assert_select "[data-controller=slider]", count: 0
  end

  test "the newest 8 call-outs show, with how many you were on and a link to Mine udrykninger" do
    me = users(:one)
    9.times { |i| Incident.create!(occurred_at: (i + 1).hours.from_now, incident_description: "Ny udrykning #{i}", compensation: 2) }
    newest = Incident.order(occurred_at: :desc, id: :desc).first
    newest.incident_participations.create!(user: me, role: "deployed")
    sign_in_as(me)

    get root_url
    assert_select "a[href^='/incidents/']", text: /Ny udrykning \d/, count: 8
    assert_select "a[href^='/incidents/']", text: /Ny udrykning 0\b/, count: 0
    assert_select "span", "Du var med på 1 af de 8 seneste"
    assert_select "a[href=?]", incidents_path(vis: "mine"), "Mine udrykninger ›"
  end
end
