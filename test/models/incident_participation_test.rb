require "test_helper"

class IncidentParticipationTest < ActiveSupport::TestCase
  setup do
    @incident = Incident.create!(occurred_at: Time.zone.local(2030, 3, 1), compensation: 4)
  end

  def on_callout(role)
    @incident.incident_participations.build(user: users(:two), role: role)
  end

  test "holdleder, indsat and chauffør get the call-out's compensation" do
    %w[leader deployed driver].each { |role| assert_equal 4, on_callout(role).hours, role }
  end

  test "ej indsat always gets 2 hours" do
    assert_equal 2, on_callout("not_deployed").hours
    @incident.compensation = 0
    assert_equal 2, on_callout("not_deployed").hours
  end

  test "Danish role names" do
    assert_equal %w[Holdleder Indsat Chauffør], %w[leader deployed driver].map { on_callout(_1).role_name }
    assert_equal "Ej indsat", on_callout("not_deployed").role_name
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
end
