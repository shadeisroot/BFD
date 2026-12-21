require "test_helper"

# Andre timer. users(:one) Alice is admin, users(:two) Bob a member.
class TimeEntriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @leader = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader)
    @other_leader = User.create!(name: "Dorte Lund", email: "dorte@example.com", password: "secret123", role: :team_leader)
    @bob = users(:two)
    @entry = TimeEntry.create!(kind: "Møde", occurred_on: Date.new(2030, 3, 4), description: "Holdmøde", created_by: @leader,
                               people: { @bob.id => "2", @leader.id => "2" })
  end

  test "a member adds hours for themself only, and they count straight away" do
    sign_in_as(@bob)
    get new_time_entry_url
    assert_response :success
    assert_select "button[data-time-entry-target=pill]", 0
    assert_select "input[name=?][value='2']", "time_entry[people][#{@bob.id}]"

    post time_entries_url, params: { time_entry: { kind: "Trim", occurred_on: "2030-03-05", description: "Løbetur",
                                                   people: { "0" => "", @bob.id => "1.5", @leader.id => "9" } } }
    entry = TimeEntry.last
    assert_redirected_to paycheck_path(aar: 2030, maaned: 3)
    assert_equal({ @bob.id => 1.5 }, entry.participants.to_h { [ _1.user_id, _1.hours_number ] }, "can't put others on it")
    assert_equal 3.5, Paycheck.new(@bob, Time.zone.local(2030, 3).all_month).other_hours

    get paycheck_url(aar: 2030, maaned: 3)
    assert_select "a[href=?]", edit_time_entry_path(entry), /Tilføjet af dig/
    assert_select "a[href=?]", edit_time_entry_path(@entry), 0

    patch time_entry_url(entry), params: { time_entry: { kind: "Kørsel", occurred_on: "2030-03-05", description: "Kørsel til kursus",
                                                         people: { "0" => "", @bob.id => "3" } } }
    assert_equal [ "Kørsel", 3 ], [ entry.reload.kind, entry.participants.sole.hours_number ]
    assert_difference("TimeEntry.count", -1) { delete time_entry_url(entry) }
  end

  test "a member can't change or delete hours a team leader added" do
    sign_in_as(@bob)
    get edit_time_entry_url(@entry)
    assert_redirected_to root_url
    patch time_entry_url(@entry), params: { time_entry: { description: "x", people: { @bob.id => "9" } } }
    delete time_entry_url(@entry)
    assert_equal "Holdmøde", @entry.reload.description
  end

  test "a team leader can change hours a member added" do
    entry = TimeEntry.create!(kind: "Trim", occurred_on: Date.new(2030, 3, 6), description: "Løbetur", created_by: @bob, people: { @bob.id => "1" })
    sign_in_as(@leader)
    patch time_entry_url(entry), params: { time_entry: { kind: "Trim", occurred_on: "2030-03-06", description: "Løbetur",
                                                         people: { "0" => "", @bob.id => "2" } } }
    assert_equal 2, entry.reload.participants.sole.hours_number
  end

  test "the form shows every team, with nobody picked" do
    sign_in_as(@leader)
    get new_time_entry_url
    assert_response :success
    assert_select "[data-time-entry-target=team]", minimum: 1
    assert_select "button[data-time-entry-target=pill][data-user-id=?]", @bob.id.to_s
    assert_select "button[data-time-entry-target=pill][aria-pressed=true]", 0
    assert_select "input[name=?][disabled]", "time_entry[people][#{@bob.id}]"
    TimeEntry::KINDS.each { |kind| assert_select "input[type=radio][value=?]", kind }
  end

  test "a team leader gets Kun mig for their own hours, admin doesn't" do
    sign_in_as(@leader)
    get new_time_entry_url
    assert_select "button[data-action='time-entry#pickOnly'][data-user-id=?]", @leader.id.to_s, "Kun mig"

    sign_in_as(users(:one))
    get new_time_entry_url
    assert_select "button[data-action='time-entry#pickOnly']", 0
  end

  test "a team leader adds hours for people on any team, and they count straight away" do
    sign_in_as(@leader)
    assert_difference("TimeEntryParticipant.count", 2) do
      post time_entries_url, params: { time_entry: { kind: "Kursus", occurred_on: "2030-03-20", description: "Røgdykkerkursus",
                                                     people: { "0" => "", @bob.id => "7.5", users(:one).id => "7" } } }
    end
    entry = TimeEntry.last
    assert_redirected_to paycheck_path(aar: 2030, maaned: 3)
    assert_equal @leader, entry.created_by
    assert_equal({ @bob.id => 7.5, users(:one).id => 7 }, entry.participants.to_h { [ _1.user_id, _1.hours_number ] })
    assert_equal 9.5, Paycheck.new(@bob, Time.zone.local(2030, 3).all_month).other_hours
  end

  test "it can't be saved without a description, without people or with too many hours" do
    sign_in_as(@leader)
    assert_no_difference("TimeEntry.count") do
      post time_entries_url, params: { time_entry: { kind: "Møde", occurred_on: "2030-03-20", description: "", people: { "0" => "" } } }
    end
    assert_response :unprocessable_entity
    assert_select "#error_explanation", /Beskrivelse skal udfyldes.*Vælg mindst én person/m

    post time_entries_url, params: { time_entry: { kind: "Møde", occurred_on: "2030-03-20", description: "Møde", people: { @bob.id => "30" } } }
    assert_response :unprocessable_entity
    assert_select "#error_explanation", /Timerne skal være mellem 0,5 og 24/
    # What was picked stays picked.
    assert_select "button[data-user-id=?][aria-pressed=true]", @bob.id.to_s
  end

  test "another team leader can change an entry: new hours, someone taken off, someone added" do
    sign_in_as(@other_leader)
    get edit_time_entry_url(@entry)
    assert_select "p", /Registreret af Carl Holm/
    assert_select "button[data-user-id=?][aria-pressed=true]", @bob.id.to_s

    patch time_entry_url(@entry), params: { time_entry: { kind: "Møde", occurred_on: "2030-03-04", description: "Holdmøde, langt",
                                                          people: { "0" => "", @bob.id => "3", @other_leader.id => "3" } } }
    assert_redirected_to paycheck_path(aar: 2030, maaned: 3)
    assert_equal({ @bob.id => 3, @other_leader.id => 3 }, @entry.reload.participants.to_h { [ _1.user_id, _1.hours_number ] })
    assert_equal @leader, @entry.created_by, "still shows who added it"
  end

  test "admin can delete an entry, and the hours are gone" do
    sign_in_as(users(:one))
    assert_difference("TimeEntryParticipant.count", -2) { delete time_entry_url(@entry) }
    assert_redirected_to paycheck_path(aar: 2030, maaned: 3)
    assert_equal 0, Paycheck.new(@bob, Time.zone.local(2030, 3).all_month).other_hours
  end
end
