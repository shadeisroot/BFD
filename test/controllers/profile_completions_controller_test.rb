require "test_helper"

# A new user's first login: one-time code → choose a password (trin 1) → Dine oplysninger (trin 2) → Forside.
# Admin only gives name, email, start date and role. users(:one) Alice is admin.
class ProfileCompletionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
    post users_url, params: { user: { name: "Gry Hansen", email: "gry@example.com", start_date: "2026-12-01", role: "member" } }
    @code = flash[:reset_code]
    @gry = User.find_by!(email: "gry@example.com")
    sign_out
    post session_url, params: { email: "gry@example.com", password: @code }
    patch password_change_url, params: { password: "grys-egen-kode", password_confirmation: "grys-egen-kode" }
  end

  test "after choosing a password, a new user goes on to fill in their details, and nothing else works until then" do
    assert_redirected_to edit_profile_completion_url
    get root_url
    assert_redirected_to edit_profile_completion_url
    get paycheck_url
    assert_redirected_to edit_profile_completion_url

    get edit_profile_completion_url
    assert_select "p", "Trin 2 af 2"
    assert_select "h1", "Dine oplysninger"
    assert_select "aside", 0, "no sidebar on this page"
  end

  test "address, birthday and mobile are required; radio and crew numbers are not" do
    patch profile_completion_url, params: { user: { address: "", phone: "", date_of_birth: "" } }
    assert_response :unprocessable_content
    assert_select "span", "Adresse skal udfyldes."
    assert_select "span", "Fødselsdag skal udfyldes."
    assert_select "span", "Mobil skal udfyldes."
    assert @gry.reload.profile_pending?

    patch profile_completion_url, params: { user: { address: "Kirkevej 1, 7080 Børkop", phone: "12", date_of_birth: Date.tomorrow } }
    assert_select "span", "Skriv et rigtigt mobilnummer, f.eks. +45 12 34 56 78."
    assert_select "span", "Fødselsdag skal være før i dag."

    patch profile_completion_url, params: { user: { address: "Kirkevej 1, 7080 Børkop", phone: "+45 22 33 44 55", date_of_birth: "1995-04-12", radio_number: "", crew_number: "" } }
    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
    assert_select "#notice", "Velkommen, Gry! Dine oplysninger er gemt."
    @gry.reload
    assert_not @gry.profile_pending?
    assert_equal [ "Kirkevej 1, 7080 Børkop", "+4522334455", Date.new(1995, 4, 12) ], [ @gry.address, @gry.phone, @gry.date_of_birth ]
  end

  test "radio and crew numbers are saved when the person knows them" do
    patch profile_completion_url, params: { user: { address: "Kirkevej 1, 7080 Børkop", phone: "+45 22 33 44 55", date_of_birth: "1995-04-12", radio_number: "2260", crew_number: "151" } }
    assert_equal %w[2260 151], @gry.reload.values_at(:radio_number, :crew_number)
  end

  test "people who already have their details are never asked" do
    sign_in_as(users(:two))
    get root_url
    assert_response :success
    get edit_profile_completion_url
    assert_redirected_to root_url
  end
end
