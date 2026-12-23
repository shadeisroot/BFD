require "test_helper"
require "open3"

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

  # app/javascript/lib/danish_validation.js
  test "the browser's own messages on a field are in Danish" do
    fields = {
      "Må højst være 20." => { type: "number", max: "20", validity: { rangeOverflow: true } },
      "Skal være mindst 1." => { type: "number", min: "1", validity: { rangeUnderflow: true } },
      "Skriv et helt tal." => { type: "number", validity: { stepMismatch: true } },
      "Skriv et tal." => { type: "number", validity: { badInput: true, valueMissing: true } },
      "Skal udfyldes." => { type: "password", validity: { valueMissing: true } },
      "Skriv en rigtig email, f.eks. navn@example.dk." => { type: "email", validity: { typeMismatch: true } },
      "Må senest være 22-12-2026." => { type: "date", max: "2026-12-22", validity: { rangeOverflow: true } },
      "Må tidligst være 23-12-2026 kl. 00:00." => { type: "datetime-local", min: "2026-12-23T00:00", validity: { rangeUnderflow: true } }
    }
    runner = Rails.root.join("test/javascript/danish_validation_runner.mjs").to_s
    output, errors, status = Open3.capture3("node", runner, stdin_data: fields.values.to_json)

    assert status.success?, errors
    assert_equal fields.keys, JSON.parse(output)
  rescue Errno::ENOENT
    raise if ENV["CI"]
    skip "Node is not installed, so the browser's messages can't be checked here"
  end
end
