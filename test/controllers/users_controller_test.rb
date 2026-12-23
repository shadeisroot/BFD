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
      post users_url, params: { user: { address: @user.address, crew_number: @user.crew_number, date_of_birth: @user.date_of_birth, email: "carol@example.com", name: @user.name, phone: @user.phone, radio_number: @user.radio_number, team_id: @user.team_id } }
    end

    assert_redirected_to user_url(User.last)
  end

  test "a new user gets the start date admin picks" do
    post users_url, params: { user: { email: "dora@example.com", name: "Dora", start_date: "2001-12-01" } }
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

  test "someone without hours, such as a user made by mistake, can be deleted" do
    mistake = User.create!(name: "Fejl Fejlsen", email: "fejl@example.com", password: "secret123")
    get user_url(mistake)
    assert_select "button", "Slet"
    assert_difference("User.count", -1) { delete user_url(mistake) }
    assert_redirected_to users_url
  end

  test "someone with hours can't be deleted, and admin can't delete their own account" do
    assert_no_difference([ "User.count", "IncidentParticipation.count" ]) do
      delete user_url(users(:two))
      assert_equal "Bob har timer og kan ikke slettes, kun markeres som fratrådt.", flash[:alert]
      delete user_url(@user)
    end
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

  test "a member can't find people by searching on their address" do
    address_setup
    sign_in_as(users(:two))

    get users_url, params: { q: { address_cont: "Carlsgade" } }
    assert_select "#user_#{@carl.id}" # the address search is ignored, so everyone is listed
    assert_select "#user_#{users(:two).id}"

    get users_url, params: { q: { name_or_email_or_phone_or_address_or_radio_number_or_team_name_or_crew_number_i_cont: "Carlsgade" } }
    assert_select "#user_#{@carl.id}", count: 1
    assert_select "#user_#{users(:two).id}" # also ignored: no one is filtered out by address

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

  test "admin can't type a new password for an existing user (they reset it instead)" do
    @other = users(:two)
    @other.update!(password: "bobs-password")
    get edit_user_url(@other)
    assert_select "input[name='user[password]']", 0
    patch user_url(@other), params: { user: { password: "admin-chose-this", password_confirmation: "admin-chose-this" } }
    assert @other.reload.authenticate("bobs-password"), "the password is unchanged"

    get new_user_url
    assert_select "input[name='user[password]']", 0, "new users get a one-time code instead"
  end

  test "Ny bruger only asks for name, email, start date and role" do
    get new_user_url
    assert_equal %w[user[email] user[name] user[role] user[start_date]],
                 css_select("form input[name^='user['], form select[name^='user[']").map { _1["name"] }.sort
  end

  # New users: no password, a one-time code for the first login instead (shown once), and "+ Opret en til".

  test "creating a user gives a one-time code for the first login, shown once" do
    post users_url, params: { user: { email: "erik@example.com", name: "Erik Holm", password: "admin-chose-this", password_confirmation: "admin-chose-this" } }
    erik = User.find_by!(email: "erik@example.com")
    code = flash[:reset_code]
    assert_redirected_to user_url(erik)
    assert_match(/\A[a-z]+-\d{6}\z/, code)
    assert erik.must_change_password?
    assert erik.never_logged_in?
    assert_not erik.authenticate("admin-chose-this"), "a password sent from outside the form is ignored"
    assert_in_delta 7.days.from_now, erik.reset_code_expires_at, 1.minute

    follow_redirect!
    assert_select "section#adgangskode h2", "Erik Holm er oprettet"
    assert_select "section#adgangskode output", code
    assert_select "a[href=?]", new_user_path, "+ Opret en til"
    assert_select "meta[name='turbo-cache-control'][content='no-cache']"

    get user_url(erik)
    assert_select "section#adgangskode output", 0, "the code is gone when the page is opened again"
    get edit_user_url(erik)
    assert_select "section#adgangskode span", "Har ikke logget ind endnu"
    assert_select "section#adgangskode button", "Lav en ny kode"

    sign_out
    post session_url, params: { email: "erik@example.com", password: code }
    assert_redirected_to edit_password_change_url
    patch password_change_url, params: { password: "eriks-egen-kode", password_confirmation: "eriks-egen-kode" }
    assert_not erik.reload.never_logged_in?
  end

  test "Mandskab shows admin who hasn't logged in yet, with a filter, and members don't see it" do
    post users_url, params: { user: { email: "frida@example.com", name: "Frida Lund" } }
    frida = User.find_by!(email: "frida@example.com")
    users(:two).reset_password!

    get users_url
    assert_select "#user_#{frida.id} span", "Har ikke logget ind endnu"
    assert_select "#user_#{users(:two).id} span", "Venter på ny adgangskode"
    assert_select "nav a", /Har ikke logget ind\s*\(2\)/

    get users_url(vis: "ventende")
    assert_select "div[id^='user_']", 2, "only the two people with a code waiting"
    assert_select "#user_#{@user.id}", 0

    sign_in_as(@carl = User.create!(name: "Carl Holm", email: "carl@example.com", password: "secret123", role: :team_leader))
    get users_url(vis: "ventende")
    assert_select "#user_#{frida.id} span", text: "Har ikke logget ind endnu", count: 0
    assert_select "#user_#{@carl.id}", 1, "the filter is admin only: Carl, who has no code waiting, is listed"
  end

  test "the admin account is not listed on Mandskab, also not when searching for it" do
    get users_url
    assert_select "#user_#{users(:one).id}", 0
    assert_select "#user_#{users(:two).id}"
    assert_select "p", /1 bruger\b/

    get users_url, params: { q: { name_or_email_or_phone_or_address_or_radio_number_or_team_name_or_crew_number_i_cont: "alice" } }
    assert_select "#user_#{users(:one).id}", 0
  end

  test "a Mandskab tile is a link to the person, and the phone number can be called" do
    users(:two).update!(phone: "+45 22 33 44 55")
    get users_url
    assert_select "#user_#{users(:two).id}.relative a[href=?][class*='after:inset-0']", user_path(users(:two)), "Bob"
    assert_select "#user_#{users(:two).id} a[href='tel:+4522334455'].relative.z-10"
  end

  test "an admin can change or remove someone else's photo" do
    bob = users(:two)
    patch user_url(bob), params: { user: { avatar: fixture_file_upload("slide.png", "image/png") } }
    assert bob.reload.avatar?

    get edit_user_url(bob)
    assert_select "section[data-controller=avatar-crop] p", /Vises i stedet for #{bob.first_name}s initialer/
    assert_select "section[data-controller=avatar-crop] img[data-avatar-crop-target=saved]"

    patch user_url(bob), params: { user: { remove_avatar: "1" } }
    assert_not bob.reload.avatar.attached?
  end

  test "Hold buttons show how many are on each team, and one shows only that team" do
    hold1 = Team.create!(name: "Hold 1", color: "red")
    carl = User.create!(name: "Carl Leder", email: "carl@example.dk", password: "secret123", team: hold1, role: :team_leader)
    get users_url
    assert_select "[role=group][aria-label='Vis hold']" do
      assert_select "button[name=hold][value=''][aria-pressed=true]", /Alle\s*2/
      assert_select "button[name=hold][value='#{hold1.id}']", /Hold 1\s*1/
      assert_select "button[name=hold][value=uden]", /Uden hold\s*1/
    end
    assert_select "#user_#{carl.id} span", "Holdleder"
    assert_select "#user_#{users(:two).id} span", text: "Holdleder", count: 0

    get users_url(hold: hold1.id)
    assert_select "button[name=hold][value='#{hold1.id}'][aria-pressed=true]"
    assert_select "#user_#{carl.id}"
    assert_select "#user_#{users(:two).id}", 0
    assert_select "p", /1 bruger på Hold 1/
    # Typing a search keeps the Hold.
    assert_select "form input[type=hidden][name=hold][value='#{hold1.id}']"

    get users_url(hold: "uden")
    assert_select "#user_#{users(:two).id}"
    assert_select "#user_#{carl.id}", 0
  end

  test "Mandskab shows 20 people at a time, and the page links keep the Hold and the search" do
    hold1 = Team.create!(name: "Hold 1", color: "red")
    people = ("a".."w").map { |letter| { name: "Person #{letter}", email: "#{letter}@example.dk", password_digest: "x", team_id: hold1.id } }
    User.insert_all!(people) # 23 people

    get users_url(hold: hold1.id, q: { name_cont: "Person" })
    assert_select "div[id^='user_']", 20
    assert_select "p", /23 brugere på Hold 1 · viser 1–20/
    next_page = css_select("nav.pagy a[aria-label=Næste]").first["href"]

    get next_page
    assert_equal [ "Person u", "Person v", "Person w" ], css_select("div[id^='user_'] a.font-semibold").map(&:text)
    assert_select "p", /23 brugere på Hold 1 · viser 21–23/
    assert_select "nav.pagy a[aria-current=page]", "2"
  end

  test "Fratrådte are split into pages too, with everyone's call-outs" do
    User.insert_all!((1..21).map { |n| { name: "Tidligere #{n.to_s.rjust(2, "0")}", password_digest: "x", left_on: Date.current } })
    last = User.find_by!(name: "Tidligere 21")
    IncidentParticipation.insert!({ incident_id: incidents(:one).id, user_id: last.id })

    get users_url(vis: "fratraadte", page: 2)
    assert_select "p", /21 fratrådte · viser 21–21/
    assert_select "turbo-frame#users", /Tidligere 21.*1 udrykning/m
  end

  test "the Søg button is red" do
    get users_url
    assert_select "input[type=submit][value='Søg'].bg-red-600"
  end

  test "the column headings stay at the top while scrolling the list" do
    get users_url
    assert_select "[data-controller=stuck].sticky", /Navn.*Kontakt.*Født.*Radio · Hold · Mandskabsnr/m
  end

  test "a person's page shows this year's numbers, their latest call-outs and their team" do
    hold1 = Team.create!(name: "Hold 1", color: "red")
    bob = users(:two)
    bob.update!(team: hold1)
    mate = User.create!(name: "Dorthe Holm", email: "dorthe@example.dk", password: "secret123", team: hold1, role: :team_leader)
    call = Incident.create!(occurred_at: 1.hour.ago, incident_description: "Brand i carport", compensation: 3)
    call.incident_participations.create!(user: bob, role: "leader")

    get user_url(bob)
    assert_select "section[aria-labelledby=i-aar]" do
      assert_select "h2", "I #{Date.current.year}"
      assert_select "a[href=?]", scoreboard_path
    end
    assert_select "section[aria-labelledby=seneste] a[href=?]", incident_path(call), /Brand i carport.*Holdleder/m
    assert_select "section[aria-labelledby=hold]" do
      assert_select "h2", "Hold 1"
      assert_select "a[href=?]", user_path(mate), /Dorthe\s*· holdleder/
    end
  end

  test "someone without call-outs or a team gets a short line instead" do
    newbie = User.create!(name: "Ny Person", email: "ny@example.dk", password: "secret123")
    get user_url(newbie)
    assert_select "section[aria-labelledby=seneste] p", "Ny har ikke været med på nogen udrykninger endnu."
    assert_select "section[aria-labelledby=hold]", 0
    assert_select "section[aria-labelledby=i-aar] span", /ingen udrykninger i år/
  end
end
