require "test_helper"

# Every error a form can show is in Danish: the message and the name of the field (config/locales/da.yml).
class DanishErrorsTest < ActiveSupport::TestCase
  # The phone_… texts are the phone gem's detailed errors, which the app doesn't use.
  test "every error message Rails can write has a Danish text" do
    keys = %i[ errors.messages activerecord.errors.messages ].flat_map { |scope| I18n.t(scope, locale: :en).keys }.uniq

    assert_equal [], keys.grep_v(/\Aphone_/).reject { |key| I18n.exists?("activerecord.errors.messages.#{key}", :da) }
  end

  test "every field that can be wrong has a Danish name" do
    Rails.application.eager_load!
    missing = ApplicationRecord.descendants.reject(&:abstract_class?).flat_map do |model|
      fields = model.validators.flat_map { |validator| validator.try(:attributes).to_a }.uniq
      fields.reject { |field| I18n.exists?("activerecord.attributes.#{model.model_name.i18n_key}.#{field}", :da) }
            .map { |field| "#{model}##{field}" }
    end

    assert_equal [], missing
  end

  test "the errors read as Danish sentences" do
    assert_equal [ "Navn skal udfyldes" ], Vehicle.new(seats: 6).tap(&:valid?).errors.full_messages
    assert_includes Vehicle.new(name: "a" * 51).tap(&:valid?).errors.full_messages, "Navn må højst være 50 tegn"
    assert_includes User.new(email: User.first.email).tap(&:valid?).errors.full_messages, "Email er allerede i brug"

    user = User.first
    user.update(password: "ny-adgangskode", password_confirmation: "noget andet", password_challenge: "forkert")
    assert_equal [ "Den gentagne adgangskode er ikke ens med den nye adgangskode", "Nuværende adgangskode er forkert" ],
                 user.errors.full_messages.sort
  end
end
