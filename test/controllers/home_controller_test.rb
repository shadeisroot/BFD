require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    sign_in_as(users(:one))
    get root_url
    assert_response :success
  end

  test "inside the app: red emblem in the sidebar and the faint emblem in the background" do
    sign_in_as(users(:one))
    get root_url
    assert_select "aside img[src*='bfc-emblem-red']"
    assert_select "img.opacity-\\[0\\.045\\][src*='bfc-emblem']", 1
  end

  test "should require login" do
    get root_url
    assert_redirected_to new_session_url
  end
end
