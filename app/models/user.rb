class User < ApplicationRecord
  include Departure # fratrådt: leaving and coming back

  # What the search on Mandskab can search in. auth_object is the person searching: only admins and team leaders
  # may search on address, so a member can't find out where someone lives by trying addresses.
  def self.ransackable_attributes(auth_object = nil)
    attributes = %w[name email phone radio_number crew_number]
    auth_object&.can_see_addresses? ? attributes + %w[address] : attributes
  end

  # The team's name can be searched on Mandskab (team_name_… in the search field).
  def self.ransackable_associations(auth_object = nil)
    %w[team]
  end

  ransacker :phone, type: :string,
            formatter: proc { |v| v.to_s.gsub(/[[:space:]().-]/, "") } do |parent|
   parent.table[:phone]
  end

  has_secure_password

  # A profile photo, shown instead of the initials. The page cuts it to a 400 × 400 square in the browser
  # (avatar_crop_controller.js), so the server stores it as it comes. Deleting the user deletes the photo too.
  has_one_attached :avatar
  AVATAR_TYPES = %w[image/jpeg image/png image/webp].freeze
  AVATAR_MAX_SIZE = 10.megabytes
  validate :avatar_is_a_small_image

  # "Fjern billede" on the form sends remove_avatar=1; the photo is deleted when the form is saved.
  attribute :remove_avatar, :boolean, default: false
  after_save :purge_avatar, if: -> { remove_avatar && !attachment_changes.key?("avatar") }
  # The team (Hold) the person is on. Empty = "Uden hold".
  belongs_to :team, optional: true
  has_many :sessions, dependent: :destroy
  has_many :incident_participations, dependent: :destroy
  has_many :incidents, through: :incident_participations
  # Andre timer (meetings, courses …) this person got.
  has_many :time_entry_participants, dependent: :delete_all
  # Drills this user leads. If the user is deleted, the drills stay and just lose their leader.
  has_many :led_drills, class_name: "Drill", foreign_key: :leader_id, inverse_of: :leader, dependent: :nullify
  normalizes :email, with: ->(e) { e.strip.downcase }

  # The day the person started in the fire brigade (Startdato). New users start today, so the form shows today's
  # date. Admin changes it for people who started before they were added here.
  attribute :start_date, :date, default: -> { Date.current }

  normalizes :phone, with: ->(value) {
    phone = Phonelib.parse(value, "DK")
    phone.possible? ? phone.e164 : value.strip
  }

  # The number in the role column gets a name. Never change the numbers, only add new ones.
  enum :role, { member: 0, team_leader: 1, admin: 2 }, default: :member, validate: true

  # Danish names for the roles, for showing on the pages.
  ROLE_NAMES = { "member" => "Medlem", "team_leader" => "Holdleder", "admin" => "Administrator" }.freeze

  validates :email, presence: true, uniqueness: true, unless: :left?
  validates :name, presence: true
  validates :address, length: { maximum: 100 }
  validates :phone, length: { maximum: 30, possible: true, allow_blank: true }
  validates :radio_number, length: { maximum: 30 }
  validates :crew_number, length: { maximum: 30 }
  validates :start_date, presence: true, unless: :left?
  # At their first login a new user must fill in these themselves (Dine oplysninger, ProfileCompletionsController).
  # Only checked there, so admin can still save a user who hasn't done it yet.
  validates :address, :phone, :date_of_birth, presence: { message: "skal udfyldes" }, on: :profile_completion
  validate :born_before_today, on: :profile_completion
  # A real phone number (Phonelib, Danish by default). The general check above only limits the length.
  validates :phone, phone: { possible: true, allow_blank: true, default_country: "DK" }, on: :profile_completion

  # Whole years in the fire brigade on the given day, e.g. 25 on the day of a 25-year jubilæum.
  def years_of_service(on = Date.current)
    years = on.year - start_date.year
    years -= 1 if on.strftime("%m%d") < start_date.strftime("%m%d") # not yet this year's start day (works for 29 Feb too)
    [ years, 0 ].max
  end

  # True when there is a saved photo to show. A photo that was just picked but not saved yet (the form had an error)
  # doesn't count, because it has no address to show it from.
  def avatar?
    avatar.attached? && avatar.blob.persisted?
  end

  # "MS" for Mette Kjær Sørensen: the first letters of the first and last name.
  def initials
    name.split.values_at(0, -1).uniq.map { |word| word[0] }.join.upcase
  end

  def first_name
    name.split.first
  end

  def role_name
    ROLE_NAMES[role]
  end

  # Admins and team leaders can see everyone's address on Mandskab. Members only see their own.
  def can_see_addresses?
    admin? || team_leader?
  end

  def can_see_address_of?(user)
    can_see_addresses? || user == self
  end

  # Passwords without email: admin gives the person a one-time code (by phone, sms or at the station), both when
  # creating a new user and when resetting a forgotten password on Rediger bruger. The person logs in with their
  # email and the code, and must then choose their own password (PasswordChangesController).
  # The code is stored hashed and works once. Words are without æ, ø and å so the code is easy to type anywhere.
  RESET_CODE_WORDS = %w[alarm brand hjelm kanon lygte pumpe sirene slange spand stige tank vand].freeze
  # A reset code is for someone waiting to log in now; a new user may not get to it the same day.
  RESET_CODE_LIFETIME = 24.hours
  FIRST_CODE_LIFETIME = 7.days

  # A new user starts with a random password nobody knows (has_secure_password needs one), and gets a code.
  def self.random_password
    SecureRandom.base58(40)
  end

  # Gives a new one-time code and returns it, e.g. "brand-739214". The code is not stored, so this is the only
  # time it can be shown. The current password stops working, and the person is logged out everywhere.
  # Columns are written directly, so an old record that no longer passes validation can still be reset.
  def issue_login_code!(lifetime:)
    code = "#{RESET_CODE_WORDS[SecureRandom.random_number(RESET_CODE_WORDS.size)]}-#{SecureRandom.random_number(1_000_000).to_s.rjust(6, "0")}"
    transaction do
      update_columns(password_digest: hash_secret(self.class.random_password), reset_code_digest: hash_secret(code),
                     reset_code_expires_at: lifetime.from_now, must_change_password: true, updated_at: Time.current)
      sessions.destroy_all
    end
    code
  end

  # A forgotten password: a code that works for RESET_CODE_LIFETIME.
  def reset_password!
    issue_login_code!(lifetime: RESET_CODE_LIFETIME)
  end

  # A new user's first login: a code that works for FIRST_CODE_LIFETIME.
  def issue_first_login_code!
    issue_login_code!(lifetime: FIRST_CODE_LIFETIME)
  end

  # Has never chosen their own password, i.e. a new user who hasn't logged in yet.
  def never_logged_in?
    password_chosen_at.nil?
  end

  # The person with this email, if the code is theirs and still valid. Used by the login form.
  def self.authenticate_by_reset_code(email:, code:)
    user = find_by(email: email.to_s.strip.downcase)
    user if user&.reset_code_matches?(code)
  end

  def reset_code_matches?(code)
    reset_code_digest.present? && reset_code_expires_at&.future? &&
      BCrypt::Password.new(reset_code_digest).is_password?(code.to_s.strip.downcase)
  end

  # A code has been made and not used yet (it may have run out: see reset_code_expires_at).
  def reset_code_waiting?
    must_change_password? && reset_code_digest.present?
  end

  # The person has chosen their new password: the code stops working.
  def choose_new_password!(password)
    self.password = password
    update_columns(password_digest: password_digest, reset_code_digest: nil, reset_code_expires_at: nil,
                   must_change_password: false, password_chosen_at: Time.current, updated_at: Time.current)
  end

  # Admins and team leaders can create and edit incidents and drills.
  def can_manage_incidents_and_drills?
    admin? || team_leader?
  end

  private
    # Only checked when a new photo comes in. The error goes on :base, so the message reads in Danish ("Profilbilledet…").
    def avatar_is_a_small_image
      return unless attachment_changes.key?("avatar")

      if avatar.blob.content_type.in?(AVATAR_TYPES)
        errors.add(:base, "Profilbilledet må højst fylde 10 MB") if avatar.blob.byte_size > AVATAR_MAX_SIZE
      else
        errors.add(:base, "Profilbilledet skal være et JPG-, PNG- eller WEBP-billede")
      end
    end

    def purge_avatar
      avatar.purge_later
      self.remove_avatar = false
    end

    def born_before_today
      errors.add(:date_of_birth, "skal være før i dag") if date_of_birth && date_of_birth >= Date.current
    end

    # Hashed like has_secure_password does it (cheaper in tests, like Rails' own passwords).
    def hash_secret(secret)
      cost = ActiveModel::SecurePassword.min_cost ? BCrypt::Engine::MIN_COST : BCrypt::Engine.cost
      BCrypt::Password.create(secret, cost: cost)
    end
end
