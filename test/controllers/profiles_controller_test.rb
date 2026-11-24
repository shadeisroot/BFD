require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two) # a normal member
    sign_in_as(@user)
  end

  test "shows your own profile" do
    get edit_profile_url
    assert_response :success
    assert_select "input[value=?]", @user.name
  end

  test "a member can change their name and contact info" do
    patch profile_url, params: { user: { name: "Bob Hansen", phone: "+45 11 22 33 44", address: "Ny Vej 1" } }
    assert_redirected_to edit_profile_url
    @user.reload
    assert_equal "Bob Hansen", @user.name
    assert_equal "Ny Vej 1", @user.address
  end

  test "empty password fields keep the old password" do
    patch profile_url, params: { user: { name: "Bob", password: "", password_confirmation: "", password_challenge: "" } }
    assert_redirected_to edit_profile_url
    assert @user.reload.authenticate("secret")
  end

  test "changing password needs the current password" do
    patch profile_url, params: { user: { password: "newsecret1", password_confirmation: "newsecret1", password_challenge: "wrong" } }
    assert_response :unprocessable_content
    assert @user.reload.authenticate("secret"), "password should not have changed"

    patch profile_url, params: { user: { password: "newsecret1", password_confirmation: "newsecret1", password_challenge: "secret" } }
    assert_redirected_to edit_profile_url
    assert @user.reload.authenticate("newsecret1")
  end

  test "cannot change role, team or email here" do
    team = Team.create!(name: "Hold 9", color: "red")
    patch profile_url, params: { user: { role: "admin", team_id: team.id, email: "hacker@example.com" } }
    @user.reload
    assert @user.member?
    assert_nil @user.team
    assert_equal "bob@example.com", @user.email
  end

  test "requires login" do
    sign_out
    get edit_profile_url
    assert_redirected_to new_session_url
  end
end
