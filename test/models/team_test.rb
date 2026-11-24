require "test_helper"

class TeamTest < ActiveSupport::TestCase
  setup do
    @leader = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader)
    @bob = users(:two)
  end

  def team(name = "Hold 1", **attrs) = Team.new(name: name, color: "red", **attrs)

  test "a team needs a name and one of the colors" do
    assert team.valid?
    assert_not team("").valid?
    assert_not team(color: "black").valid?
  end

  test "names are unique, whatever the case" do
    team("Hold 1").save!
    duplicate = team("hold 1")
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "er allerede navnet på et andet hold"
  end

  test "the leader must have the team leader role, and can lead one team only" do
    assert_not team(leader: @bob).valid?, "Bob is a member, not a team leader"

    team("Hold 1", leader: @leader).save!
    second = team("Hold 2", leader: @leader)
    assert_not second.valid?
    assert_includes second.errors[:leader_id], "leder allerede et andet hold"
  end

  test "the leader is put on the team" do
    hold = team(leader: @leader)
    hold.save!
    assert_equal hold, @leader.reload.team
  end

  test "members picked on the form are moved onto the team, and people left out end up without a team" do
    old = team("Hold 1", member_ids: [ @bob.id ])
    old.save!
    assert_equal old, @bob.reload.team

    new_team = team("Hold 2", member_ids: [ @bob.id ])
    new_team.save!
    assert_equal new_team, @bob.reload.team, "Bob moved to Hold 2"

    new_team.update!(member_ids: [])
    assert_nil @bob.reload.team
  end

  test "the admin account is never put on a team" do
    hold = team(member_ids: [ users(:one).id ])
    hold.save!
    assert_nil users(:one).reload.team
  end

  test "a team with members can't be deleted" do
    hold = team(member_ids: [ @bob.id ])
    hold.save!
    assert_not hold.destroy
    assert_match "Holdet kan ikke slettes, fordi det har 1 medlem", hold.errors.full_messages.first

    hold.update!(member_ids: [])
    assert hold.destroy
  end

  test "ordered puts Hold 2 before Hold 10" do
    %w[Hold\ 10 Hold\ 2 Hold\ 1].each { |name| team(name).save! }
    assert_equal [ "Hold 1", "Hold 2", "Hold 10" ], Team.ordered.pluck(:name)
  end

  test "a leader can't be moved to another team, and stops leading when no longer a team leader" do
    hold1 = team("Hold 1", leader: @leader)
    hold1.save!
    hold2 = team("Hold 2")
    hold2.save!

    @leader.reload.team = hold2
    assert_not @leader.valid?
    assert_match "er holdleder for Hold 1", @leader.errors[:team].first

    @leader.reload.member!
    assert_nil hold1.reload.leader
  end
end
