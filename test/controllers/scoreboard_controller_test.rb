require "test_helper"

class ScoreboardControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    sign_in_as(users(:one))
    get scoreboard_url
    assert_response :success
  end

  test "should require login" do
    get scoreboard_url
    assert_redirected_to new_session_url
  end
end
