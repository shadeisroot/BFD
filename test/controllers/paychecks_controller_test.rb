require "test_helper"

class PaychecksControllerTest < ActionDispatch::IntegrationTest
  test "should get show" do
    sign_in_as(users(:one))
    get paycheck_url
    assert_response :success
  end

  test "should require login" do
    get paycheck_url
    assert_redirected_to new_session_url
  end
end
