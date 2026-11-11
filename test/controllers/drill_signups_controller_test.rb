require "test_helper"

class DrillSignupsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @drill = Drill.create!(title: "Røgdykning", drill_type: "smoke_diving", held_at: 3.days.from_now)
    sign_in_as(@user)
  end

  test "signs up the logged-in user" do
    assert_difference("@drill.drill_participations.count", 1) do
      post drill_signup_url(@drill)
    end
    assert @drill.signed_up?(@user)
  end

  test "signing up twice does not make a second row" do
    post drill_signup_url(@drill)
    assert_no_difference("DrillParticipation.count") do
      post drill_signup_url(@drill)
    end
  end

  test "removes the sign-up" do
    @drill.drill_participations.create!(user: @user)
    assert_difference("@drill.drill_participations.count", -1) do
      delete drill_signup_url(@drill)
    end
  end

  test "cannot sign up for a drill that is over" do
    @drill.update!(held_at: 2.days.ago)
    assert_no_difference("DrillParticipation.count") do
      post drill_signup_url(@drill)
    end
  end

  test "cannot sign up for another team's drill" do
    @user.update!(team_number: "1")
    @drill.update!(team_number: "2")
    assert_no_difference("DrillParticipation.count") do
      post drill_signup_url(@drill)
    end
  end

  test "requires login" do
    sign_out
    post drill_signup_url(@drill)
    assert_redirected_to new_session_url
  end
end
