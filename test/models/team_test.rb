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

  test "a team's leaders are its members with the Holdleder role, and there can be several" do
    dina = User.create!(name: "Dina Lund", email: "dina@example.com", password: "secret123", role: :team_leader)
    hold = team(member_ids: [ @leader.id, dina.id, @bob.id ])
    hold.save!

    assert_equal [ "Carl Holm", "Dina Lund" ], hold.reload.leaders.map(&:name), "Bob is a member, not a team leader"
  end

  test "a team without anyone with the Holdleder role has no leaders" do
    hold = team(member_ids: [ @bob.id ])
    hold.save!
    assert_empty hold.reload.leaders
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

  test "a team leader can move to another team, and stops being one of its leaders when the role is taken away" do
    hold1 = team("Hold 1", member_ids: [ @leader.id ])
    hold1.save!
    hold2 = team("Hold 2")
    hold2.save!

    @leader.reload.update!(team: hold2)
    assert_equal [ @leader ], hold2.reload.leaders
    assert_empty hold1.reload.leaders

    @leader.member!
    assert_empty hold2.reload.leaders
  end
end
