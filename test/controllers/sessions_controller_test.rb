require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = User.take }

  test "new" do
    get new_session_path
    assert_response :success
  end

  test "create with valid credentials" do
    post session_path, params: { email: @user.email, password: "secret" }

    assert_redirected_to root_path
    assert cookies[:session_id]
  end

  test "create with invalid credentials" do
    post session_path, params: { email: @user.email, password: "wrong" }

    assert_redirected_to new_session_path
    assert_nil cookies[:session_id]

    follow_redirect!
    assert_select "#alert", "Forkert email eller adgangskode. Prøv igen."
    assert_select "input[type=password].border-red-400" # the password field is marked red
  end

  test "login page is in Danish and has the show-password button" do
    get new_session_path
    assert_select "h1", "Log ind"
    assert_select "a[href=?]", new_password_path, text: "Glemt adgangskode?"
    assert_select "[data-controller=password-visibility] button", "Vis"
  end

  test "login page shows the red BFC emblem and no faint background emblem" do
    get new_session_path
    assert_select "img[src*='bfc-emblem-red'][alt='BFC emblem']"
    assert_select "img[src*='bfc-emblem-']:not([src*='red'])", count: 0
  end

  test "destroy" do
    sign_in_as(User.take)

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:session_id]
  end

  test "Back after logging in: someone who is logged in goes to the Forside, not a login form inside the app" do
    post session_path, params: { email: @user.email, password: "secret" }
    assert_redirected_to root_path
    get new_session_path
    assert_redirected_to root_path
  end

  test "the login page tells Turbo not to keep a copy of it" do
    get new_session_path
    assert_select "meta[name='turbo-cache-control'][content='no-cache']"
  end
end
