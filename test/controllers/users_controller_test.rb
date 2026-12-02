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

  # Addresses: admins and team leaders see everyone's, members only their own.

  def address_setup
    users(:two).update!(address: "Bobvej 2, 7080 Børkop")
    @carl = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader,
                         address: "Carlsgade 9, 7080 Børkop")
  end

  test "admins and team leaders see addresses on the list and on a person's page" do
    address_setup
    [ @user, @carl ].each do |viewer|
      sign_in_as(viewer)
      get users_url
      assert_select "#user_#{users(:two).id}", /Bobvej 2/
      get user_url(users(:two))
      assert_select "dt", "Adresse"
      assert_select "dd", "Bobvej 2, 7080 Børkop"
    end
  end

  test "a member doesn't see other people's addresses, only their own" do
    address_setup
    sign_in_as(users(:two))

    get users_url
    assert_select "#user_#{@carl.id}" do
      assert_select "div", text: /Carlsgade/, count: 0
      assert_select "div", text: "Ingen adresse", count: 0
    end
    assert_select "#user_#{users(:two).id}", /Bobvej 2/

    get user_url(@carl)
    assert_select "dt", text: "Adresse", count: 0
    assert_no_match "Carlsgade", response.body

    get user_url(users(:two))
    assert_select "dd", "Bobvej 2, 7080 Børkop"
  end

  test "a member gets no addresses in the JSON, except their own" do
    address_setup
    sign_in_as(users(:two))

    get users_url(format: :json)
    people = response.parsed_body.index_by { _1["id"] }
    assert_not people[@carl.id].key?("address")
    assert_equal "Bobvej 2, 7080 Børkop", people[users(:two).id]["address"]

    get user_url(@carl, format: :json)
    assert_not response.parsed_body.key?("address")
  end

  test "a member can't find people by searching on their address" do
    address_setup
    sign_in_as(users(:two))

    get users_url, params: { q: { address_cont: "Carlsgade" } }
    assert_select "#user_#{@carl.id}" # the address search is ignored, so everyone is listed
    assert_select "#user_#{@user.id}"

    get users_url, params: { q: { name_or_email_or_phone_or_address_or_radio_number_or_team_name_or_crew_number_i_cont: "Carlsgade" } }
    assert_select "#user_#{@carl.id}", count: 1
    assert_select "#user_#{@user.id}" # also ignored: no one is filtered out by address

    get users_url, params: { q: { name_or_email_or_phone_or_radio_number_or_team_name_or_crew_number_i_cont: "Carlsgade" } }
    assert_select "#user_#{@carl.id}", count: 0
  end

  test "a team leader can search on address" do
    address_setup
    sign_in_as(@carl)
    get users_url, params: { q: { name_or_email_or_phone_or_address_or_radio_number_or_team_name_or_crew_number_i_cont: "Bobvej" } }
    assert_select "#user_#{users(:two).id}"
    assert_select "#user_#{@user.id}", count: 0
  end
end
