require "test_helper"

class IncidentParticipationTest < ActiveSupport::TestCase
  setup do
    @incident = Incident.create!(occurred_at: Time.zone.local(2030, 3, 1), compensation: 4)
  end

  def on_callout(role)
    @incident.incident_participations.build(user: users(:two), role: role)
  end

  test "holdleder and indsat (also a driver) get the call-out's compensation" do
    %w[leader deployed].each { |role| assert_equal 4, on_callout(role).hours, role }
    assert_equal 4, on_callout("deployed").tap { _1.drove = true }.hours
  end

  test "ej indsat always gets 2 hours" do
    assert_equal 2, on_callout("not_deployed").hours
    @incident.compensation = 0
    assert_equal 2, on_callout("not_deployed").hours
  end

  test "hours from a swap win over the usual rule, also in SQL" do
    on_callout("deployed").tap { _1.paid_hours = 1 }.save!
    @incident.incident_participations.create!(user: users(:one), role: :not_deployed)
    assert_equal [ 1, 2 ], @incident.incident_participations.map(&:hours).sort
    assert_equal 3, IncidentParticipation.where(incident: @incident).joins(:incident).pick(IncidentParticipation.hours_sum).to_i
  end

  test "Danish role names, and Chauffør for whoever drove" do
    assert_equal %w[Holdleder Indsat Ej\ indsat], %w[leader deployed not_deployed].map { on_callout(_1).role_name }
    assert_equal "Chauffør", on_callout("deployed").tap { _1.drove = true }.role_label
    assert_equal "Holdleder", on_callout("leader").tap { _1.drove = true }.role_label, "a leader who drove is still the leader"
  end

  test "Ej indsat sit in no vehicle and drove nothing" do
    vehicle = Vehicle.create!(name: "Autosprøjte")
    person = on_callout("not_deployed").tap { _1.vehicle = vehicle; _1.drove = true }
    person.valid?
    assert_nil person.vehicle
    assert_not person.drove?
  end

  test "an unknown role is not allowed" do
    assert_not on_callout("captain").valid?
  end

  test "the database allows only one team leader per call-out" do
    @incident.incident_participations.create!(user: users(:one), role: :leader)
    assert_raises(ActiveRecord::RecordNotUnique) do
      @incident.incident_participations.new(user: users(:two), role: :leader).save!(validate: false)
    end
  end

  test "the hours SQL uses the right role number and the 2 hours" do
    assert_includes IncidentParticipation::HOURS_SUM_SQL, "role = #{IncidentParticipation.roles[:not_deployed]} THEN #{IncidentParticipation::NOT_DEPLOYED_HOURS} ELSE"
  end

  test "seat names: Chauffør, Holdleder on the passenger seat, then numbers from 1" do
    label = ->(seat, leader: false, leader_in_front: false) { IncidentParticipation.seat_label(seat, leader:, leader_in_front:) }

    assert_equal "Chauffør", label.(0)
    assert_equal "Chauffør / Holdleder", label.(0, leader: true)
    assert_equal "Holdleder", label.(1, leader: true, leader_in_front: true)
    assert_equal %w[1 2], [ label.(2, leader_in_front: true), label.(3, leader_in_front: true) ], "behind a holdleder the numbers start at 1"
    assert_equal %w[1 2 3], [ label.(1), label.(2), label.(3) ], "without a holdleder in front, the passenger seat is 1"
    assert_equal "", label.(nil)
  end
end
