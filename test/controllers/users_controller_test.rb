require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
  end

  test "should get index" do
    get users_url
    assert_response :success
  end

  test "should get new" do
    get new_user_url
    assert_response :success
  end

  test "should create user" do
    assert_difference("User.count") do
      post users_url, params: { user: { address: @user.address, crew_number: @user.crew_number, date_of_birth: @user.date_of_birth, email: "carol@example.com", name: @user.name, password: "secret", password_confirmation: "secret", phone: @user.phone, radio_number: @user.radio_number, team_id: @user.team_id } }
    end

    assert_redirected_to user_url(User.last)
  end

  test "a new user gets the start date admin picks" do
    post users_url, params: { user: { email: "dora@example.com", name: "Dora", password: "secret", password_confirmation: "secret", start_date: "2001-12-01" } }
    assert_equal Date.new(2001, 12, 1), User.find_by!(email: "dora@example.com").start_date
  end

  test "the start date can be changed" do
    patch user_url(@user), params: { user: { start_date: "1998-05-04" } }
    assert_redirected_to user_url(@user)
    assert_equal Date.new(1998, 5, 4), @user.reload.start_date
  end

  test "should show user" do
    get user_url(@user)
    assert_response :success
  end

  test "should get edit" do
    get edit_user_url(@user)
    assert_response :success
  end

  test "should update user" do
    patch user_url(@user), params: { user: { address: @user.address, crew_number: @user.crew_number, date_of_birth: @user.date_of_birth, email: @user.email, name: @user.name, password: "secret", password_confirmation: "secret", phone: @user.phone, radio_number: @user.radio_number, team_id: @user.team_id } }
    assert_redirected_to user_url(@user)
  end

  test "should destroy user" do
    assert_difference("User.count", -1) do
      delete user_url(@user)
    end

    assert_redirected_to users_url
  end
end
