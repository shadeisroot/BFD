require "test_helper"

# Admin resets a password without email: a one-time code, login with it, then a new password must be chosen.
# users(:one) Alice is admin, users(:two) Bob a member.
class PasswordResetsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:one)
    @bob = users(:two)
    @bob.update!(password: "old-password-1")
  end

  def reset_bob
    sign_in_as(@admin)
    post user_password_reset_url(@bob)
    assert_redirected_to edit_user_url(@bob, anchor: "adgangskode")
    flash[:reset_code]
  end

  def log_in(email, password)
    sign_out
    post session_url, params: { email: email, password: password }
  end

  test "admin sees the reset card on Rediger bruger, but not on their own page" do
    sign_in_as(@admin)
    get edit_user_url(@bob)
    assert_select "section#adgangskode button", "Nulstil adgangskode"
    assert_select "section#adgangskode form[action=?]", user_password_reset_path(@bob)

    get edit_user_url(@admin)
    assert_select "section#adgangskode", 0
  end

  test "only admin can reset, and not their own password" do
    sign_in_as(users(:two))
    post user_password_reset_url(@admin)
    assert_redirected_to root_url
    assert_not @admin.reload.must_change_password?

    sign_in_as(@admin)
    post user_password_reset_url(@admin)
    assert_not @admin.reload.must_change_password?
  end

  test "a reset logs the person out everywhere, stops the old password, and shows the code once" do
    bob_session = @bob.sessions.create!
    code = reset_bob
    assert_match(/\A[a-z]+-\d{6}\z/, code)
    assert_not Session.exists?(bob_session.id), "Bob is logged out everywhere"
    assert @bob.reload.must_change_password?
    assert_not @bob.reset_code_digest.include?(code), "the code is stored hashed"

    follow_redirect!
    assert_select "section#adgangskode output", code
    assert_select "meta[name='turbo-cache-control'][content='no-cache']"
    assert_select "span", "Venter på at Bob bruger koden"

    get edit_user_url(@bob)
    assert_select "section#adgangskode output", 0, "the code is gone when the page is opened again"
    assert_select "section#adgangskode button", "Lav en ny kode"

    log_in(@bob.email, "old-password-1")
    assert_redirected_to new_session_url
  end

  test "the person logs in with the code and must choose a new password before anything else" do
    code = reset_bob
    log_in(@bob.email.upcase, " #{code.upcase} ")
    assert_redirected_to edit_password_change_url

    get root_url
    assert_redirected_to edit_password_change_url, "nothing else works until the new password is chosen"
    get incidents_url
    assert_redirected_to edit_password_change_url

    get edit_password_change_url
    assert_select "h1", "Vælg ny adgangskode"
    assert_select "aside", 0, "no sidebar on this page"

    patch password_change_url, params: { password: "kort", password_confirmation: "kort" }
    assert_response :unprocessable_content
    assert_select "#alert", "Adgangskoden skal være mindst 8 tegn."

    patch password_change_url, params: { password: "ny-adgangskode", password_confirmation: "noget-andet" }
    assert_select "#alert", "De to adgangskoder er ikke ens."

    patch password_change_url, params: { password: "ny-adgangskode", password_confirmation: "ny-adgangskode" }
    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
    assert_select "#notice", "Din adgangskode er gemt."
    assert_not @bob.reload.must_change_password?

    log_in(@bob.email, code)
    assert_redirected_to new_session_url, "the code works only once"
    log_in(@bob.email, "ny-adgangskode")
    assert_redirected_to root_url
  end

  test "a code stops working after 24 hours, and a new code replaces the old one" do
    old_code = reset_bob
    new_code = reset_bob
    log_in(@bob.email, old_code)
    assert_redirected_to new_session_url

    travel 25.hours do
      log_in(@bob.email, new_code)
      assert_redirected_to new_session_url
      sign_in_as(@admin)
      get edit_user_url(@bob)
      assert_select "span", "Koden er udløbet"
    end
  end

  test "a code only works for the person it was made for" do
    code = reset_bob
    log_in(@admin.email, code)
    assert_redirected_to new_session_url
  end

  test "someone who doesn't need a new password is sent on from the change page" do
    sign_in_as(@bob)
    get edit_password_change_url
    assert_redirected_to root_url
  end

  test "you can log out while a new password is waiting" do
    code = reset_bob
    log_in(@bob.email, code)
    delete session_url
    assert_redirected_to new_session_url
  end
end
