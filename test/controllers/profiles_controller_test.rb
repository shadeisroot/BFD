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

  test "the profile page has the Profilbillede card" do
    get edit_profile_url
    assert_select "section[data-controller=avatar-crop]" do
      assert_select "h2", "Profilbillede"
      assert_select "input[type=file][name='user[avatar]'][accept=?]", "image/jpeg,image/png,image/webp"
      assert_select "input[type=hidden][name='user[remove_avatar]'][value='0']"
      assert_select "span", @user.initials
    end
    assert_select "form[enctype='multipart/form-data']"
  end

  test "you can add a profile photo, and it shows instead of your initials" do
    patch profile_url, params: { user: { avatar: fixture_file_upload("slide.png", "image/png") } }
    assert_redirected_to edit_profile_url
    assert @user.reload.avatar?

    get users_url
    assert_select "#user_#{@user.id} img.rounded-full[alt='']"
    assert_select "aside img.rounded-full, nav img.rounded-full", minimum: 1 # the menu
  end

  test "Fjern billede deletes the photo" do
    @user.avatar.attach(fixture_file_upload("slide.png", "image/png"))
    patch profile_url, params: { user: { remove_avatar: "1" } }
    assert_redirected_to edit_profile_url
    assert_not @user.reload.avatar.attached?
  end

  test "a file that isn't a photo is refused, and nothing else is saved" do
    patch profile_url, params: { user: { name: "Nyt Navn", avatar: fixture_file_upload("notes.txt", "text/plain") } }
    assert_response :unprocessable_content
    assert_select "#error_explanation li", "Profilbilledet skal være et JPG-, PNG- eller WEBP-billede"
    assert_not @user.reload.avatar.attached?
    assert_not_equal "Nyt Navn", @user.name
  end
end
