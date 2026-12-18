require "test_helper"

class VehicleTest < ActiveSupport::TestCase
  test "a vehicle needs a unique name and 1 to 20 seats" do
    Vehicle.create!(name: "Autosprøjte")
    assert_not Vehicle.new(name: "autosprøjte").valid?, "the same name, whatever the case"
    assert_not Vehicle.new(name: "").valid?
    assert_not Vehicle.new(name: "Bil", seats: 0).valid?
    assert Vehicle.new(name: "Bil", seats: 9).valid?
  end

  test "it starts in service, and has Danish status names" do
    vehicle = Vehicle.create!(name: "Autosprøjte")
    assert vehicle.in_service?
    assert_equal "I drift", vehicle.status_name
    vehicle.workshop!
    assert_equal "På værksted", vehicle.status_name
  end

  test "a vehicle used on a call-out can't be deleted; an unused one can" do
    used = Vehicle.create!(name: "Autosprøjte")
    incidents(:one).incident_participations.create!(user: users(:two), vehicle: used)
    assert_not used.destroy
    assert_match "kan ikke slettes, fordi det er brugt på 1 udrykning", used.errors.full_messages.first

    assert Vehicle.create!(name: "Ubrugt").destroy
  end

  test "a normal number plate is saved with its spaces, a custom one as it was typed" do
    { "ab12345" => "AB 12 345", "AB-12-345" => "AB 12 345", "A B1 2345" => "AB 12 345",
      "brand 1" => "BRAND 1", "bfc112" => "BFC112", "Børkop" => "BØRKOP", "B1" => "B1", "BRAND12" => "BRAND12" }.each do |typed, saved|
      vehicle = Vehicle.new(name: "Pladebil", plate: typed)
      assert vehicle.valid?, typed
      assert_equal saved, vehicle.plate
    end
    [ "A", "AB 12 3456", "BRANDBIL", "AB 12 3!5" ].each { |typed| assert_not Vehicle.new(name: "Pladebil", plate: typed).valid?, typed }
    assert Vehicle.new(name: "Pladebil", plate: "").valid?, "the plate can be left empty"
  end
end
