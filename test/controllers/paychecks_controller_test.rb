require "test_helper"

class PaychecksControllerTest < ActionDispatch::IntegrationTest
  test "should get show" do
    get paychecks_show_url
    assert_response :success
  end
end
