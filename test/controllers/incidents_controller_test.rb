require "test_helper"

class IncidentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
    # 2 call-outs come from the fixtures; 30 more gives 32 = two pages of 25.
    30.times do |i|
      Incident.create!(incident_number: 100 + i, occurred_at: Time.zone.local(2026, 1, 1) + i.days, compensation: 1,
                       incident_description: i < 5 ? "Brand i skur" : "Trafikuheld")
    end
  end

  def rows = css_select("a[id^='incident_']")

  test "the first page shows 25 call-outs and the total" do
    get incidents_url
    assert_response :success
    assert_equal 25, rows.size
    assert_select "p", /32 udrykninger · viser 1–25/
    assert_select "nav.pagy.series-nav"
  end

  test "page 2 shows the rest" do
    get incidents_url(page: 2)
    assert_equal 7, rows.size
    assert_select "p", /viser 26–32/
    assert_select "nav.pagy a[aria-current=page]", "2"
  end

  test "the page links are in Danish" do
    get incidents_url
    assert_select "nav.pagy a[aria-label=Næste]"
  end

  test "searching filters before paging, and the page links keep the search" do
    get incidents_url(q: { incident_number_text_or_address_or_incident_description_or_users_name_i_cont: "Trafikuheld" })
    assert_select "p", /25 udrykninger/
    assert_equal 25, rows.size
    assert_select "nav.pagy", 0 # 25 results fit on one page, so no page links
  end

  test "the new call-out form shows the next number and has no number field" do
    travel_to Time.zone.local(2030, 3, 1) do
      sign_in_as(users(:one)) # the session from setup has been idle for years by 2030, so it has expired
      get new_incident_url
      assert_select "span", /1\s*· sættes automatisk/
      assert_select "input[name='incident[incident_number]']", 0
    end
  end

  test "creating a call-out gives it the next number and ignores a number sent from the form" do
    leader = User.create!(name: "Carl", email: "carl@example.com", password: "secret123", role: :team_leader)
    post incidents_url, params: { incident: { incident_number: "999", occurred_at: Time.zone.local(2030, 3, 1, 10), compensation: 2, leader_id: leader.id } }
    callout = Incident.order(:created_at).last
    assert_equal 1, callout.incident_number
    assert_redirected_to incident_url(callout)

    post incidents_url, params: { incident: { occurred_at: Time.zone.local(2030, 3, 2, 10), compensation: 2, leader_id: leader.id } }
    assert_equal 2, Incident.order(:created_at).last.incident_number
  end

  test "the number can still be corrected when editing" do
    callout = Incident.create!(occurred_at: Time.zone.local(2030, 3, 1), compensation: 1)
    get edit_incident_url(callout)
    assert_select "input[name='incident[incident_number]']"
    patch incident_url(callout), params: { incident: { incident_number: "42" } }
    assert_equal 42, callout.reload.incident_number
  end

  test "a page past the end does not crash" do
    get incidents_url(page: 99)
    assert_response :success
  end

  test "no page links when everything fits on one page" do
    Incident.where(incident_number: 100...130).destroy_all
    get incidents_url
    assert_select "nav.pagy", 0
    assert_select "p", /2 udrykninger/
  end

  test "the form has a Sted field that starts as Børkop, and what is written there is saved" do
    get new_incident_url
    assert_select "label[for='incident_address']", "Sted"
    assert_select "input[name='incident[address]'][value='Børkop']"

    leader = User.create!(name: "Carl", email: "carl@example.com", password: "secret123", role: :team_leader)
    post incidents_url, params: { incident: { occurred_at: Time.zone.local(2030, 3, 1, 10), compensation: 2, leader_id: leader.id,
                                              address: "Industrivej 41, 7080 Børkop" } }
    assert_equal "Industrivej 41, 7080 Børkop", Incident.order(:created_at).last.address
  end

  # Order: newest year first, highest number first within the year

  def numbers_shown = rows.map { |row| Incident.find(row["id"].delete_prefix("incident_")).incident_number }

  test "the list shows the newest year first, and the highest number first within each year" do
    Incident.where(incident_number: 100...130).destroy_all
    Incident.create!(incident_number: 180, occurred_at: Time.zone.local(2025, 12, 30), compensation: 1)
    Incident.create!(incident_number: 9, occurred_at: Time.zone.local(2026, 2, 1), compensation: 1)
    Incident.create!(incident_number: 10, occurred_at: Time.zone.local(2026, 1, 15), compensation: 1) # an earlier date, but a higher number

    get incidents_url
    assert_equal [ 902, 901, 10, 9, 180 ], numbers_shown
  end

  test "clicking Nr flips the numbers within each year, but the newest year stays first" do
    Incident.where(incident_number: 100...130).destroy_all
    Incident.create!(incident_number: 180, occurred_at: Time.zone.local(2025, 12, 30), compensation: 1)
    Incident.create!(incident_number: 5, occurred_at: Time.zone.local(2026, 2, 1), compensation: 1)

    get incidents_url(q: { s: "number asc" })
    assert_equal [ 5, 901, 902, 180 ], numbers_shown
  end

  test "searching a number finds every number that contains it" do
    get incidents_url(q: { incident_number_text_or_address_or_incident_description_or_users_name_i_cont: "12" })
    assert_equal [ 129, 128, 127, 126, 125, 124, 123, 122, 121, 120, 112 ], numbers_shown
  end

  test "searching a name lists a call-out once, also when several on it match" do
    Incident.where(incident_number: 100...130).destroy_all
    callout = Incident.create!(incident_number: 7, occurred_at: Time.zone.local(2026, 3, 1), compensation: 1)
    %w[Anna Hanna].each { |name| callout.users << User.create!(name: name, email: "#{name.downcase}@example.com", password: "secret123") }

    get incidents_url(q: { incident_number_text_or_address_or_incident_description_or_users_name_i_cont: "anna" })
    assert_equal [ 7 ], numbers_shown
    assert_select "p", /1 udrykning\b/
  end

  # Month headings and date blocks

  test "the list has a heading per month with the month's count, and a date block on each row" do
    get incidents_url
    # setup: 30 call-outs 1 January – 30 January 2026 (numbers 100–129), fixtures: 2 on 2 November 2026
    assert_select "h2", "november 2026"
    assert_select "h2", "januar 2026"
    assert_select "h2 + span", "2 udrykninger"
    assert_select "h2 + span", "30 udrykninger", "the whole month counts, also the rows on page 2"

    row = css_select("a#incident_#{incidents(:one).id}").first
    assert_match(/\b2\s+nov\b/, row.text)
    # The fixture says 13:09 in UTC, which is 14:09 in Danish time. \s+: the HTML may break the line between them.
    assert_match(/kl\.\s+14:09/, row.text)
  end

  test "a month split across pages gets its heading again on the next page" do
    get incidents_url(page: 2)
    assert_select "h2", "januar 2026"
    assert_select "h2", text: "november 2026", count: 0
  end

  test "the month counts follow the search" do
    get incidents_url(q: { incident_number_text_or_address_or_incident_description_or_users_name_i_cont: "Brand i skur" })
    assert_select "h2", "januar 2026"
    assert_select "h2 + span", "5 udrykninger"
  end

  # The crew in a row: badges in the team colors (holdleder first), "+N" after 4, and the number of people.

  def crew_callout(size)
    leader = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader)
    others = Array.new(size - 1) { |i| User.create!(name: "Person #{i + 1}", email: "p#{i}@example.com", password: "secret123") }
    Incident.new(occurred_at: Time.zone.local(2030, 3, 1, 10), compensation: 3, address: "Brejning").tap do |callout|
      callout.assign_crew(others.to_h { [ _1.id, "deployed" ] }, leader.id)
      callout.save!
    end
  end

  test "a row shows the crew as badges with the holdleder first, +N after four, and how many people" do
    callout = crew_callout(6)
    get incidents_url
    assert_select "a#incident_#{callout.id}" do
      assert_select "span[title='Carl Holm · Holdleder']:first-child", "CH"
      assert_select "span[title*=' · ']", 4, "four badges, then +2"
      assert_select "span", "+2"
      assert_select "span", "6 personer"
      assert_select "span", /Brejning/
      assert_select "div", "3 timer"
    end
  end

  test "searching for a person shows their name in the row, with the match marked" do
    callout = crew_callout(2)
    get incidents_url(q: { incident_number_text_or_address_or_incident_description_or_users_name_i_cont: "holm" })
    assert_select "a#incident_#{callout.id} mark", "Holm"
    assert_select "a#incident_#{callout.id} span", text: "2 personer", count: 0
  end

  test "a call-out without crew says so" do
    get incidents_url
    assert_select "a#incident_#{Incident.find_by!(incident_number: 129).id}", /Ingen deltagere/
  end

  # Mine udrykninger: only the call-outs you were on.

  test "Mine udrykninger shows only the call-outs you were on, and keeps the search" do
    bob = users(:two)
    mine = crew_callout(2).tap { |c| c.incident_participations.create!(user: bob) }
    sign_in_as(bob)

    get incidents_url
    assert_select "nav[aria-label='Vis'] a", /Mine udrykninger\s*\(2\)/, "fixture call-out two + this one"
    assert_operator rows.size, :>, 2

    get incidents_url(vis: "mine")
    assert_select "nav[aria-label='Vis'] a[aria-current='page']", /Mine udrykninger/
    assert_equal [ mine.id, incidents(:two).id ].sort, rows.map { _1["id"].delete_prefix("incident_").to_i }.sort
    assert_select "input[type=hidden][name=vis][value=mine]", 1, "the search keeps Mine"

    get incidents_url(vis: "mine", q: { incident_number_text_or_address_or_incident_description_or_users_name_i_cont: "Brejning" })
    assert_equal [ mine.id ], rows.map { _1["id"].delete_prefix("incident_").to_i }
  end

  test "Mine udrykninger with none says so, and admin has no switch" do
    newbie = User.create!(name: "Ny Person", email: "ny@example.com", password: "secret123")
    sign_in_as(newbie)
    get incidents_url(vis: "mine")
    assert_select "div", /Du har ikke været med på nogen udrykninger endnu/

    sign_in_as(users(:one))
    get incidents_url
    assert_select "nav[aria-label='Vis']", 0
  end

  test "the form has the most used categories as buttons, the picked one pressed" do
    2.times { |i| Incident.create!(occurred_at: 1.day.ago + i.minutes, compensation: 1, category_id: 14) }
    Incident.create!(occurred_at: 2.days.ago, compensation: 1, category_id: 2)

    get new_incident_url
    assert_select "[data-controller=category-picker] button[data-id]", 2
    assert_select "button[data-id='14'][title='Brugt 2 gange de sidste 12 måneder']", "Brandalarm"
    assert_select "button[data-id] + button[data-id='2']", "Trafik ulykke"
    assert_select "[data-controller=category-picker] input[data-category-picker-target=description]" # it writes the name here
  end

  test "Afgang and Ankomst are saved as typed and shown with Udkald" do
    callout = incidents(:one)
    callout.update!(occurred_at: Time.zone.local(2026, 7, 5, 23, 55))
    patch incident_url(callout), params: { incident: { departed_at: "23:59", arrived_at: "00:06" } }

    get incident_url(callout)
    assert_select "dd span", /Udkald\s*23:55/
    assert_select "dd span", /Afgang\s*23:59/
    assert_select "dd span", /Ankomst\s*00:06/

    get edit_incident_url(callout)
    assert_select "input[type=time][name='incident[departed_at]'][value='23:59']"
    assert_select "input[type=time][name='incident[arrived_at]'][value='00:06']"
  end

  test "Afgang and Ankomst can be left empty" do
    callout = incidents(:one)
    patch incident_url(callout), params: { incident: { departed_at: "", arrived_at: "" } }
    assert_redirected_to incident_url(callout)
    get incident_url(callout)
    assert_select "dd span", /Ankomst\s*Ikke udfyldt/
  end

  test "the 8 newest call-outs stand beside the new form, also after an error, but not when editing" do
    newest = Incident.create!(occurred_at: Time.zone.local(2030, 1, 2, 3, 4), compensation: 1, incident_description: "Nyeste", address: "Brejning")

    get new_incident_url
    assert_select "aside a[target=_blank]", 8
    assert_select "aside a:first-of-type[href='#{incident_path(newest)}']", /Nyeste\s*Udr\. 1 · kl\. 03:04 · Brejning/

    post incidents_url, params: { incident: { compensation: -1 } }
    assert_response :unprocessable_entity
    assert_select "aside a[target=_blank]", 8

    get edit_incident_url(newest)
    assert_select "aside a[target=_blank]", 0
  end
end
