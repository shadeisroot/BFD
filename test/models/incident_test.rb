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
    assert_equal 8, callout.incident_number
  end

  test "the first call-out of a new year gets number 1" do
    incident("180", Time.zone.local(2030, 12, 30)).save!
    callout = Incident.create!(occurred_at: Time.zone.local(2031, 1, 2), compensation: 1)
    assert_equal 1, callout.incident_number
  end

  test "a call-out without a date gets the next number in this year" do
    travel_to Time.zone.local(2030, 6, 1) do
      incident("4", Time.zone.local(2030, 1, 1)).save!
      assert_equal 5, Incident.create!(compensation: 1).incident_number
    end
  end

  test "a number that is already set is kept" do
    callout = Incident.create!(incident_number: "99", occurred_at: Time.zone.local(2030, 5, 1), compensation: 1)
    assert_equal 99, callout.incident_number
  end

  test "editing a call-out does not clash with itself" do
    callout = incident("1", Time.zone.local(2026, 3, 1))
    callout.save!
    callout.address = "Ny vej 1"
    assert callout.valid?
  end

  # The crew (assign_crew)

  def team_leader(name)
    User.create!(name: name, email: "#{name.downcase}@example.com", password: "secret123", role: :team_leader)
  end

  test "the crew is saved with roles, and the leader is set apart" do
    leader = team_leader("Carl")
    callout = incident("1", Time.zone.local(2030, 3, 1))
    callout.assign_crew({ users(:two).id.to_s => "not_deployed" }, leader.id)
    callout.save!

    assert_equal({ leader.id => "leader", users(:two).id => "not_deployed" },
                 callout.incident_participations.reload.to_h { [ _1.user_id, _1.role ] })
  end

  test "the admin account is never put on a call-out" do
    callout = incident("1", Time.zone.local(2030, 3, 1))
    callout.assign_crew({ users(:one).id.to_s => "deployed" }, team_leader("Carl").id)
    callout.save!
    assert_not_includes callout.users.reload, users(:one)
  end

  test "a call-out from the form needs a team leader" do
    callout = incident("1", Time.zone.local(2030, 3, 1))
    callout.assign_crew({ users(:two).id.to_s => "deployed" }, nil)
    assert_not callout.valid?
    assert_includes callout.errors[:base], "Vælg hvem der var holdleder"
  end

  test "the team leader must have the team leader role" do
    callout = incident("1", Time.zone.local(2030, 3, 1))
    callout.assign_crew({}, users(:two).id) # Bob is a member
    assert_not callout.valid?
    assert_includes callout.errors[:base], "Bob er ikke holdleder"
  end

  test "people left out are taken off, and roles can be changed" do
    carl = team_leader("Carl")
    dina = team_leader("Dina")
    callout = incident("1", Time.zone.local(2030, 3, 1))
    callout.assign_crew({ users(:two).id.to_s => "deployed", dina.id.to_s => "deployed" }, carl.id)
    callout.save!

    callout.reload.assign_crew({ dina.id.to_s => "not_deployed" }, carl.id)
    callout.save!
    assert_equal({ carl.id => "leader", dina.id => "not_deployed" },
                 callout.incident_participations.reload.to_h { [ _1.user_id, _1.role ] })
  end

  test "changing the team leader keeps the old one as Indsat" do
    carl = team_leader("Carl")
    dina = team_leader("Dina")
    callout = incident("1", Time.zone.local(2030, 3, 1))
    callout.assign_crew({}, carl.id)
    callout.save!

    # This is what the form sends when the admin switches leader: the old one is now a normal row.
    callout.reload.assign_crew({ carl.id.to_s => "deployed" }, dina.id)
    callout.save! # would hit the "one leader" index if Carl didn't step down first
    assert_equal({ carl.id => "deployed", dina.id => "leader" },
                 callout.incident_participations.reload.to_h { [ _1.user_id, _1.role ] })
  end

  test "total hours: everyone gets the compensation, ej indsat 2" do
    callout = Incident.new(occurred_at: Time.zone.local(2030, 3, 1), compensation: 5)
    callout.assign_crew({ users(:two).id.to_s => "not_deployed" }, team_leader("Carl").id)
    assert_equal 5 + 2, callout.total_hours
  end

  # The pin (latitude + longitude)

  test "a pin is both numbers or neither" do
    callout = incident("1", Time.zone.local(2030, 3, 1))
    assert callout.valid?, "no pin is fine"

    callout.latitude = 55.64
    assert_not callout.valid?
    assert_includes callout.errors[:base], "Pinnen mangler en koordinat. Sæt pinnen igen på kortet"

    callout.longitude = 9.67
    assert callout.valid?
    assert callout.pin?
  end

  test "the pin must be in Denmark" do
    callout = incident("1", Time.zone.local(2030, 3, 1))
    callout.latitude, callout.longitude = 52.52, 13.40 # Berlin
    assert_not callout.valid?
    assert_includes callout.errors[:base], "Pinnen skal ligge i Danmark"
  end

  test "with_pin only finds call-outs that have a pin" do
    with = incident("1", Time.zone.local(2030, 3, 1)).tap { _1.assign_attributes(latitude: 55.64, longitude: 9.67) }
    with.save!
    incident("2", Time.zone.local(2030, 3, 2)).save!
    assert_equal [ with ], Incident.with_pin.where(occurred_at: Time.zone.local(2030).all_year).to_a
  end

  test "recent means the last 30 days" do
    travel_to Time.zone.local(2030, 6, 30, 12) do
      assert incident("1", 29.days.ago).recent?
      assert_not incident("2", 31.days.ago).recent?
      assert_not Incident.new.recent?, "no date is not recent"
    end
  end

  test "numbers count as numbers: after 9 and 10 comes 11 (as text, 9 was the highest)" do
    incident(9, Time.zone.local(2030, 1, 1)).save!
    incident(10, Time.zone.local(2030, 1, 2)).save!
    assert_equal 11, Incident.next_number_for(2030)
  end

  test "the number must be a whole number above 0" do
    callout = incident(1, Time.zone.local(2030, 3, 1))
    callout.save!
    [ nil, 0, -3 ].each do |bad|
      callout.incident_number = bad
      assert_not callout.valid?, "#{bad.inspect} should not be allowed"
      assert_includes callout.errors[:incident_number], "skal være et helt tal over 0"
    end
  end
end
