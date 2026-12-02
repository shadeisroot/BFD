require "test_helper"

# Løndata's sums: the call-out's aflønning for Holdleder, Chauffør and Indsat, and 2 hours for Ej indsat.
class PaycheckTest < ActiveSupport::TestCase
  setup do
    @carl = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader)
    @dina = User.create!(name: "Dina Lund", email: "dina@example.com", password: "secret123")
    @truck = Vehicle.create!(name: "Autosprøjte", seats: 6)
  end

  def callout(at, hours, roles, driver: nil)
    Incident.new(occurred_at: at, compensation: hours).tap do |incident|
      vehicles = driver ? { driver.id => @truck.id } : nil
      incident.assign_crew(roles.to_h { |user, role| [ user.id, role ] }, @carl.id, vehicles: vehicles, seats: (driver ? { driver.id => 0 } : nil))
      incident.save!
    end
  end

  test "adds up the hours in the period by role" do
    callout(Time.zone.local(2030, 3, 2, 10), 3, { @dina => "deployed" }, driver: @dina)
    callout(Time.zone.local(2030, 3, 9, 10), 5, { @dina => "not_deployed" })
    callout(Time.zone.local(2030, 3, 20, 10), 4, { @dina => "deployed" })
    callout(Time.zone.local(2030, 4, 1, 10), 4, { @dina => "deployed" }) # next month, not counted

    march = Paycheck.new(@dina, Time.zone.local(2030, 3).all_month)
    assert_equal 3, march.count
    assert_equal 3 + 2 + 4, march.hours
    assert_equal({ count: 1, hours: 3 }, march.by_role["Chauffør"])
    assert_equal({ count: 1, hours: 2 }, march.by_role["Ej indsat"])
    assert_equal({ count: 1, hours: 4 }, march.by_role["Indsat"])
    assert_equal({ count: 0, hours: 0 }, march.by_role["Holdleder"])
    assert_equal [ 20, 9, 2 ], march.participations.map { _1.incident.occurred_at.day }, "newest first"

    assert_equal({ count: 4, hours: 3 + 5 + 4 + 4 }, Paycheck.new(@carl, Time.zone.local(2030).all_year).by_role["Holdleder"])
  end

  test "months gives the hours for each month of the year" do
    callout(Time.zone.local(2030, 1, 5, 10), 3, { @dina => "deployed" })
    callout(Time.zone.local(2030, 1, 6, 10), 2, { @dina => "deployed" })
    callout(Time.zone.local(2030, 12, 31, 22), 4, { @dina => "deployed" })
    assert_equal [ 5, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4 ], Paycheck.months(@dina, 2030)
  end

  test "everyone has one line per person, not the admin account" do
    callout(Time.zone.local(2030, 3, 2, 10), 3, { @dina => "deployed" })
    everyone = Paycheck.everyone(Time.zone.local(2030, 3).all_month)
    assert_not_includes everyone.map(&:user), users(:one), "Alice is admin"
    assert_equal 3, everyone.find { _1.user == @dina }.hours
    assert_equal 0, everyone.find { _1.user == users(:two) }.hours
  end
end
