require "test_helper"

# "Glemt adgangskode?": no email, it only says to contact an administrator.
class PasswordsControllerTest < ActionDispatch::IntegrationTest
  test "says to contact an administrator, and has no email form" do
    get new_password_path
    assert_response :success
    assert_select "p", "Kontakt en administrator for at få en ny adgangskode."
    assert_select "input[type=email]", 0
    assert_select "a[href=?]", new_session_path
  end

  test "someone who is logged in goes to the Forside instead" do
    sign_in_as(users(:two))
    get new_password_path
    assert_redirected_to root_path
  end
end
