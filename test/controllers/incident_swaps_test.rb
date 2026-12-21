require "test_helper"

# Afløsning on a call-out: who went home, who took over, their hours, and who sat where afterwards.
# The call-out starts at 22:30 with Carl (holdleder), Bob (drives) and Eva. It pays 8 hours.
class IncidentSwapsTest < ActionDispatch::IntegrationTest
  include ActionView::RecordIdentifier

  setup do
    @bob = users(:two)
    @carl = person("Carl Holm", role: :team_leader)
    @dina = person("Dina Lund", role: :team_leader)
    @eva = person("Eva Krog")
    @finn = person("Finn Vad")
    @truck = Vehicle.create!(name: "Autosprøjte", seats: 6)
    @tanker = Vehicle.create!(name: "Vandtender", seats: 2)
    sign_in_as(users(:one))
  end

  def person(name, **extra)
    User.create!(name: name, email: "#{name.parameterize}@example.com", password: "secret123", **extra)
  end

  def swap(clock, out, into = nil, out_hours: 4, in_hours: 4)
    { clock: clock, out_user_id: out.id, in_user_id: into&.id.to_s, out_hours: out_hours, in_hours: into ? in_hours : "" }
  end

  def callout_params(*swaps, seats_after: {}, crew: { @bob => "deployed", @eva => "deployed" }, leader: @carl)
    { incident: { occurred_at: Time.zone.local(2030, 3, 1, 22, 30), compensation: 8, leader_id: leader.id,
                  crew: { "0" => "" }.merge(crew.to_h { |user, role| [ user.id.to_s, role ] }),
                  vehicles: { @bob.id.to_s => @truck.id, @carl.id.to_s => @truck.id, @eva.id.to_s => @truck.id },
                  seats: { @bob.id.to_s => 0, @carl.id.to_s => 1, @eva.id.to_s => 2 },
                  swaps: swaps.each_with_index.to_h { |row, i| [ i.to_s, row ] }, seats_after: seats_after } }
  end

  def save_callout(...)
    post incidents_url, params: callout_params(...)
    @callout = Incident.order(:created_at).last
    assert_redirected_to incident_url(@callout)
    @callout
  end

  def hours(callout = @callout)
    callout.incident_participations.reload.to_h { |p| [ p.user.first_name, p.hours ] }
  end

  def on(user)
    @callout.incident_participations.find_by!(user: user)
  end

  def errors_for(...)
    assert_no_difference("Incident.count") { post incidents_url, params: callout_params(...) }
    assert_response :unprocessable_entity
    css_select("#error_explanation li").map { |li| li.text.strip }
  end

  test "some are relieved: they and the replacement get their own hours, the rest the full ones" do
    save_callout(swap("02:30", @eva, @finn, out_hours: 5, in_hours: 3))
    assert_equal({ "Carl" => 8, "Bob" => 8, "Eva" => 5, "Finn" => 3 }, hours)
    assert_not on(@finn).from_start?

    get incident_url(@callout)
    assert_select "#afloesning h3", "Kl. 02:30"
    assert_select "#afloesning p", /Eva Krog\s+afløst af\s+.*Finn Vad/m
    assert_select "small", "Til kl. 02:30"
    assert_select "small", "Fra kl. 02:30"
    assert_select "b", "24 timer i alt"
  end

  test "Løndata, Scoretavle and the SQL sum use the same hours" do
    save_callout(swap("02:30", @eva, @finn, out_hours: 5, in_hours: 3))
    range = Time.zone.local(2030, 3).all_month
    assert_equal 5, Paycheck.new(@eva, range).hours
    assert_equal 3, Paycheck.new(@finn, range).hours
    scores = Scoreboard.new(range).ranked.to_h { |s| [ s[:user].first_name, s[:hours] ] }
    assert_equal({ "Carl" => 8, "Bob" => 8, "Eva" => 5, "Finn" => 3 }, scores)
  end

  test "someone who comes back gets both parts, and it is one call-out" do
    save_callout(swap("04:30", @finn, @eva, out_hours: 4, in_hours: 2), swap("23:45", @eva, @finn, out_hours: 1, in_hours: 4))
    assert_equal({ "Carl" => 8, "Bob" => 8, "Eva" => 3, "Finn" => 4 }, hours)
    assert_equal 1, Paycheck.new(@eva, Time.zone.local(2030, 3).all_month).count
    get incident_url(@callout)
    assert_equal [ "Kl. 23:45", "Kl. 04:30" ], css_select("#afloesning h3").map(&:text), "sorted from when the call-out began"
    assert_select "small", "Til kl. 23:45 og fra kl. 04:30"
  end

  test "Løndata says who was relieved, on the call-outs it happened" do
    save_callout(swap("02:30", @eva, @finn), swap("04:30", @finn, @eva), swap("04:30", @bob))
    notes = { @eva => [ "Afløst kl. 02:30 af Finn Vad", "Afløste Finn Vad kl. 04:30" ],
              @finn => [ "Afløste Eva Krog kl. 02:30", "Afløst kl. 04:30 af Eva Krog" ],
              @bob => [ "Tog hjem kl. 04:30" ], @carl => [] }
    notes.each do |user, expected|
      get paycheck_url(aar: 2030, maaned: 3, person: user.id)
      assert_equal expected, css_select("##{dom_id(on(user))} span.text-amber-800").map(&:text), user.name
    end
  end

  test "going home without a replacement is fine, and Ej indsat keeps the 2 hours" do
    save_callout(swap("02:30", @bob), swap("02:30", @eva, out_hours: 7), crew: { @bob => "deployed", @eva => "not_deployed" })
    assert_equal({ "Carl" => 8, "Bob" => 4, "Eva" => 2 }, hours)
    assert_equal "Ej indsat", on(@eva).role_label
  end

  test "a replacement who goes home again gets the hours typed for them, and so does their replacement" do
    save_callout(swap("02:30", @eva, @finn, out_hours: 2, in_hours: 6), swap("04:00", @finn, @dina, out_hours: 3, in_hours: 3))
    assert_equal({ "Carl" => 8, "Bob" => 8, "Eva" => 2, "Finn" => 3, "Dina" => 3 }, hours)
  end

  test "whoever relieves an Ej indsat is Ej indsat too and gets 2 hours, whatever was typed" do
    save_callout(swap("02:30", @eva, @finn, out_hours: 2, in_hours: 6), crew: { @bob => "deployed", @eva => "not_deployed" })
    assert_equal({ "Carl" => 8, "Bob" => 8, "Eva" => 2, "Finn" => 2 }, hours)
    assert_equal [ "Ej indsat", "Ej indsat" ], [ on(@eva), on(@finn) ].map(&:role_label)

    patch incident_url(@callout), params: callout_params(swap("02:30", @bob, @finn, in_hours: 4), crew: { @bob => "deployed", @eva => "not_deployed" })
    assert on(@finn).deployed?, "relieving someone deployed instead makes them deployed again (he drives Bob's truck)"
    assert_equal 4, on(@finn).hours
  end

  test "the holdleder is relieved by another holdleder, and both are shown as holdleder" do
    save_callout(swap("02:30", @carl, @dina))
    assert_equal %w[Holdleder Holdleder], [ on(@carl), on(@dina) ].map(&:role_label)
    assert_equal @carl, @callout.reload.leader.user
    get incident_url(@callout)
    assert_select "span", /2 holdledere/

    assert_equal [ "Vælg hvem der tog over som holdleder efter Carl Holm" ], errors_for(swap("02:30", @carl))
    assert_equal [ "Finn Vad er ikke holdleder og kan ikke tage over som holdleder" ], errors_for(swap("02:30", @carl, @finn))
  end

  test "the replacement gets the seat, unless other seats were picked" do
    save_callout(swap("02:30", @bob, @finn))
    assert_equal({ "02:30" => { @finn.id.to_s => "#{@truck.id}:0", @carl.id.to_s => "#{@truck.id}:1", @eva.id.to_s => "#{@truck.id}:2" } }, @callout.reload.seats_after)
    assert_equal "Chauffør", on(@finn).role_label

    picked = { "02:30" => { @eva.id.to_s => "#{@truck.id}:0", @carl.id.to_s => "#{@truck.id}:1", @finn.id.to_s => "#{@truck.id}:2" } }
    save_callout(swap("02:30", @bob, @finn), seats_after: picked)
    assert_equal %w[Chauffør Chauffør Indsat], [ on(@bob), on(@eva), on(@finn) ].map(&:role_label)

    get incident_url(@callout)
    assert_equal [ "Fra start", "Fra 02:30" ], css_select("[data-seat-moments-target=button]").map(&:text)
    assert_select "[data-seat-moments-target=panel]", 2
    assert_select "[data-seat-moments-target=panel][hidden] a", /Finn Vad/
  end

  test "picked seats that can't be right are ignored" do
    gone = { "02:30" => { @bob.id.to_s => "#{@truck.id}:0" } }
    twice = { "02:30" => { @eva.id.to_s => "#{@truck.id}:0", @carl.id.to_s => "#{@truck.id}:0" } }
    other_truck = { "02:30" => { @eva.id.to_s => "#{@tanker.id}:0" } }
    [ gone, twice, other_truck, { "02:30" => "x" } ].each do |seats|
      save_callout(swap("02:30", @bob, @finn), seats_after: seats)
      assert_equal "#{@truck.id}:0", @callout.reload.seats_after["02:30"][@finn.id.to_s], seats.inspect
    end
  end

  test "lines that can't be right are explained" do
    assert_equal [ "Finn Vad var der ikke kl. 02:30 og kan ikke tage hjem" ], errors_for(swap("02:30", @finn))
    assert_equal [ "Bob var der allerede kl. 02:30 og kan ikke afløse Eva Krog" ], errors_for(swap("02:30", @eva, @bob))
    assert_equal [ "Skriv hvad klokken var, da Eva Krog tog hjem" ], errors_for(swap("", @eva))
    assert_equal [ "Skriv timer for Eva Krog", "Skriv timer for Finn Vad" ], errors_for(swap("02:30", @eva, @finn, out_hours: "", in_hours: "-1"))
    assert_select "[data-swaps-rows-value*='02:30']", 1, "the lines are still on the form"
  end

  test "editing: change the swap, or take it off" do
    save_callout(swap("02:30", @eva, @finn))
    get edit_incident_url(@callout)
    assert_select "[data-crew-target=pill][data-user-id='#{@finn.id}'][aria-pressed=false]", 1, "a replacement isn't picked in step 1"

    patch incident_url(@callout), params: callout_params(swap("03:00", @eva, @dina, out_hours: 5))
    assert_equal({ "Carl" => 8, "Bob" => 8, "Eva" => 5, "Dina" => 4 }, hours)

    patch incident_url(@callout), params: callout_params
    assert_equal({ "Carl" => 8, "Bob" => 8, "Eva" => 8 }, hours)
    assert_empty @callout.reload.swaps
    get incident_url(@callout)
    assert_select "#afloesning", 0
    assert_select "[data-seat-moments-target=button]", 0
  end

  test "a replacement can be moved to the crew from the start, and the other way" do
    save_callout(swap("02:30", @eva, @finn))
    patch incident_url(@callout), params: callout_params(crew: { @bob => "deployed", @finn => "deployed" })
    assert_equal({ "Carl" => 8, "Bob" => 8, "Finn" => 8 }, hours)
    patch incident_url(@callout), params: callout_params(swap("02:30", @bob, @finn), crew: { @bob => "deployed" })
    assert_equal({ "Carl" => 8, "Bob" => 4, "Finn" => 4 }, hours)
  end

  test "a call-out with swaps can be deleted, and so can a person on it" do
    save_callout(swap("02:30", @eva, @finn))
    @finn.destroy!
    get incident_url(@callout)
    assert_select "#afloesning p", /Eva Krog\s+tog hjem uden afløser/
    assert_difference("IncidentSwap.count", -1) { delete incident_url(@callout) }
    assert_redirected_to incidents_url
  end
end
