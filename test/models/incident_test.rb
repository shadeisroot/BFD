require "test_helper"

class IncidentTest < ActiveSupport::TestCase
  def incident(number, time)
    Incident.new(incident_number: number, occurred_at: time, compensation: 1)
  end

  test "the same number can be used again the next year" do
    incident("1", Time.zone.local(2025, 3, 1)).save!
    assert incident("1", Time.zone.local(2026, 3, 1)).valid?
  end

  test "the same number twice in one year is not allowed" do
    incident("1", Time.zone.local(2026, 3, 1)).save!
    second = incident("1", Time.zone.local(2026, 9, 1))
    assert_not second.valid?
    assert_includes second.errors[:incident_number], "er allerede brugt i 2026"
  end

  test "the database also refuses a number twice in one year" do
    incident("1", Time.zone.local(2026, 3, 1)).save!
    assert_raises(ActiveRecord::RecordNotUnique) do
      incident("1", Time.zone.local(2026, 9, 1)).save!(validate: false)
    end
  end

  test "just after midnight on 1 January belongs to the new year (Danish time)" do
    incident("1", Time.zone.local(2025, 12, 31, 23, 30)).save!
    assert incident("1", Time.zone.local(2026, 1, 1, 0, 30)).save
  end

  test "a new call-out gets the next number in its year" do
    incident("1", Time.zone.local(2030, 2, 1)).save!
    incident("7", Time.zone.local(2030, 3, 1)).save!
    callout = Incident.create!(occurred_at: Time.zone.local(2030, 4, 1), compensation: 1)
    assert_equal "8", callout.incident_number
  end

  test "the first call-out of a new year gets number 1" do
    incident("180", Time.zone.local(2030, 12, 30)).save!
    callout = Incident.create!(occurred_at: Time.zone.local(2031, 1, 2), compensation: 1)
    assert_equal "1", callout.incident_number
  end

  test "a call-out without a date gets the next number in this year" do
    travel_to Time.zone.local(2030, 6, 1) do
      incident("4", Time.zone.local(2030, 1, 1)).save!
      assert_equal "5", Incident.create!(compensation: 1).incident_number
    end
  end

  test "a number that is already set is kept" do
    callout = Incident.create!(incident_number: "99", occurred_at: Time.zone.local(2030, 5, 1), compensation: 1)
    assert_equal "99", callout.incident_number
  end

  test "editing a call-out does not clash with itself" do
    callout = incident("1", Time.zone.local(2026, 3, 1))
    callout.save!
    callout.address = "Ny vej 1"
    assert callout.valid?
  end
end
