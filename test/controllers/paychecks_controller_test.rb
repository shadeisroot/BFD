require "test_helper"

# Løndata. users(:one) Alice is admin, users(:two) Bob a member.
class PaychecksControllerTest < ActionDispatch::IntegrationTest
  include TeamsHelper
  setup do
    @carl = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader)
    @bob = users(:two)
    travel_to Time.zone.local(2030, 3, 25, 12)
    @march = Incident.new(occurred_at: Time.zone.local(2030, 3, 10, 9, 30), compensation: 3, incident_description: "Brand i carport", address: "Brejning", vejle_incident_number: "4821")
    @march.assign_crew({ @bob.id => "deployed" }, @carl.id)
    @march.save!
    @february = Incident.new(occurred_at: Time.zone.local(2030, 2, 3, 9), compensation: 5)
    @february.assign_crew({ @bob.id => "not_deployed" }, @carl.id)
    @february.save!
  end

  teardown { travel_back }

  test "should require login" do
    get paycheck_url
    assert_redirected_to new_session_url
  end

  test "Løndata opens on last month, the one that gets paid" do
    sign_in_as(@bob)
    get paycheck_url
    assert_select "span", "Februar 2030"
    assert_select "span", /2 timer/, "2 hours as Ej indsat in February"

    # In January that is December last year.
    travel_to Time.zone.local(2031, 1, 10, 12) do
      sign_in_as(@bob) # months later, so the old login has run out
      get paycheck_url
      assert_select "span", "December 2030"
    end

    # A year still opens on this year.
    get paycheck_url(periode: "aar")
    assert_select "span", "2030"
  end

  test "a member sees their own hours for a month, with Mine udrykninger" do
    sign_in_as(@bob)
    get paycheck_url(aar: 2030, maaned: 3)
    assert_response :success
    assert_select "span", /Dine timer/
    assert_select "h2", "Mine udrykninger"
    assert_select "a#incident_participation_#{@march.incident_participations.find_by!(user: @bob).id}" do
      assert_select "span", "Brand i carport"
      assert_select "span", /Brejning/
      assert_select "span", "Indsat"
      assert_select "span", "3 timer"
    end
    assert_select "span", /\+1 timer.*mod februar/m, "3 hours now, 2 as Ej indsat in February"
  end

  test "a year shows each month, and a month links to that month" do
    sign_in_as(@bob)
    get paycheck_url(periode: "aar", aar: 2030)
    assert_select "h2", "Mine udrykninger måned for måned"
    assert_select "a[href=?]", paycheck_path(aar: 2030, maaned: 2), /februar.*1 udrykning.*2 timer/m
    assert_select "a[href=?]", paycheck_path(aar: 2030, maaned: 4), { count: 0 }, "April 2030 hasn't happened yet"
  end

  test "a member can't look at someone else's hours" do
    sign_in_as(@bob)
    get paycheck_url(person: @carl.id)
    assert_select "h2", "Mine udrykninger"
    assert_select "span", text: /Carl Holm · timer/, count: 0
  end

  test "admin sees everyone in a table and can open one person" do
    sign_in_as(users(:one))
    get paycheck_url(aar: 2030, maaned: 3)
    assert_select "h2", "Alle i mandskabet"
    assert_select "tr#paycheck_user_#{@carl.id}", /Carl Holm.*1.*1.*0.*0.*0.*3/m
    assert_select "tr#paycheck_user_#{users(:one).id}", { count: 0 }, "the admin account isn't a person"
    # Next to the table: the totals, the CSV file and each team's hours.
    assert_select "aside" do
      assert_select "span", /Timer i alt/
      assert_select "a[href=?]", paycheck_path(format: :csv, aar: 2030, maaned: 3), /Hent som CSV/
      assert_select "section[aria-labelledby=timer-pr-hold]", /#{team_label(@carl.team)}\s+\d+/
    end

    get paycheck_url(person: @carl.id)
    assert_select "h2", "Carls udrykninger"
    assert_select "span", /Carl Holm · timer/
    assert_select "a", "‹ Tilbage til alle"
  end

  test "admin can download the table as a CSV file that opens in Danish Excel" do
    @bob.update!(crew_number: "117")
    sign_in_as(users(:one))
    get paycheck_url
    assert_select "a[href=?]", paycheck_path(aar: 2030, maaned: 2, format: :csv), /Hent som CSV/, "last month by default"

    get paycheck_url(aar: 2030, maaned: 3, format: :csv)
    assert_response :success
    assert_equal "text/csv; charset=utf-8", response.media_type + "; charset=" + response.charset
    assert_match 'filename="loendata-2030-03.csv"', response.headers["Content-Disposition"]

    body = response.body.dup.force_encoding("UTF-8")
    assert body.start_with?("\uFEFF"), "the mark that tells Excel it is UTF-8"
    rows = CSV.parse(body.delete_prefix("\uFEFF"), col_sep: ";")
    assert_equal Paycheck::CSV_HEADERS, rows.first
    assert_includes rows, [ "Carl Holm", nil, nil, "1", "1", "0", "0", "0", "3", "0", "0", "3" ]
    assert_includes rows, [ "Bob", "117", users(:two).team&.name, "1", "0", "0", "1", "0", "3", "0", "0", "3" ]
    assert_not rows.any? { _1.first == users(:one).name }, "not the admin account"

    get paycheck_url(periode: "aar", aar: 2030, format: :csv)
    assert_match 'filename="loendata-2030.csv"', response.headers["Content-Disposition"]
    assert_includes CSV.parse(response.body.dup.force_encoding("UTF-8").delete_prefix("\uFEFF"), col_sep: ";"), [ "Bob", "117", users(:two).team&.name, "2", "0", "0", "1", "1", "5", "0", "0", "5" ]
  end

  test "only admin can download the CSV file" do
    sign_in_as(@carl)
    get paycheck_url(format: :csv)
    assert_redirected_to root_url
  end

  test "Andre timer count in Løndata, the table and the CSV file, in whole hours" do
    TimeEntry.create!(kind: "Kursus", occurred_on: Date.new(2030, 3, 12), description: "Røgdykkerkursus, Vejle", created_by: @carl,
                      people: { @bob.id => "1.5", @carl.id => "7" })

    sign_in_as(@bob)
    get paycheck_url(aar: 2030, maaned: 3)
    assert_select "span", /5\s*timer/, "3 from the call-out and 1,5 from the course, rounded up to 2"
    assert_select "h2", "Mine andre timer"
    assert_select "div[id^=time_entry_participant]", /Kursus.*Røgdykkerkursus, Vejle.*Tilføjet af Carl Holm.*2 timer/m
    assert_select "a[href=?]", new_time_entry_path, 1, "a member adds hours for themself"

    sign_in_as(users(:one))
    get paycheck_url(aar: 2030, maaned: 3)
    assert_select "tr#paycheck_user_#{@bob.id}", /Bob.*3\s+0\s+2\s+5/m
    assert_select "section#andre-timer, section[aria-labelledby=andre-timer]", /Røgdykkerkursus, Vejle.*9 timer/m

    get paycheck_url(aar: 2030, maaned: 3, format: :csv)
    rows = CSV.parse(response.body.dup.force_encoding("UTF-8").delete_prefix("\uFEFF"), col_sep: ";")
    assert_equal [ "3", "0", "2", "5" ], rows.find { _1.first == "Bob" }.last(4)
  end

  test "a team leader gets Tilføj timer and the list of every entry in the period" do
    TimeEntry.create!(kind: "Møde", occurred_on: Date.new(2030, 2, 4), description: "Holdmøde", created_by: users(:one), people: { @bob.id => "2" })
    sign_in_as(@carl)
    get paycheck_url
    assert_select "a[href=?]", new_time_entry_path, /Tilføj timer/
    assert_select "section[aria-labelledby=andre-timer]", /Andre timer i februar 2030.*Holdmøde.*af Alice/m
  end
end
