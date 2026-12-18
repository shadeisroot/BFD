require "test_helper"

class DrillCalendarTest < ActiveSupport::TestCase
  def ics(**attributes)
    drill = Drill.create!(title: "Røgdykning", drill_type: "smoke_diving", held_at: Time.zone.local(2030, 1, 14, 18, 30), **attributes)
    DrillCalendar.new(drill, url: "https://bfc.example/drills/#{drill.id}").to_ics
  end

  test "has the title, place and time, in UTC for winter and summer" do
    file = ics(end_time: "21:00", location: "Øvelsestårnet")
    assert file.start_with?("BEGIN:VCALENDAR\r\nVERSION:2.0\r\n")
    assert file.end_with?("END:VEVENT\r\nEND:VCALENDAR\r\n")
    assert_match(/^UID:drill-\d+@bfc\.example\r$/, file)
    [ "DTSTART:20300114T173000Z", "DTEND:20300114T200000Z", "SUMMARY:Røgdykning", "LOCATION:Øvelsestårnet" ].each { |line| assert_includes file, "#{line}\r\n" }

    assert_includes ics(held_at: Time.zone.local(2030, 7, 1, 18, 30)), "DTSTART:20300701T163000Z\r\n"
  end

  test "without an end time it lasts an hour, and empty fields are left out" do
    file = ics
    assert_includes file, "DTEND:20300114T183000Z\r\n"
    assert_no_match(/LOCATION|DESCRIPTION/, file)
  end

  test "commas, semicolons and new lines are written the way calendars need them" do
    file = ics(title: "Øvelse; a, b", description: "Mød op\r\nkl. 18\\19")
    assert_includes file, 'SUMMARY:Øvelse\; a\, b'
    assert_includes file, 'DESCRIPTION:Mød op\nkl. 18\\\\19'
  end

  test "long lines are split without breaking æ, ø and å" do
    text = "æøå " * 60
    file = ics(description: text.strip)
    assert file.valid_encoding?
    assert file.split("\r\n").all? { |line| line.bytesize <= 75 }
    assert_includes file.gsub("\r\n ", ""), "DESCRIPTION:#{text.strip}\r\n"
  end
end
