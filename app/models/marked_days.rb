# Mærkedage on the Forside: coming birthdays (from date_of_birth) and jubilæer (every 5 years from start_date).
#
#   days = MarkedDays.new(Date.current)
#   days.today      # => the ones on the day itself, shown as big cards at the top of the Forside
#   days.birthdays  # => the coming birthdays, soonest first (not today's)
#   days.jubilees   # => the coming jubilæer, soonest first (not today's)
#
# Each is a MarkedDays::Day: the user, :birthday or :jubilee, the date, days until it, and the years it marks.
class MarkedDays
  BIRTHDAY_DAYS = 45 # how far ahead birthdays are shown
  JUBILEE_DAYS = 60  # how far ahead jubilæer are shown
  JUBILEE_EVERY = 5  # a jubilæum every 5 years: 5, 10, 15, ...

  Day = Data.define(:user, :kind, :date, :days, :years) do
    def today? = days.zero?
    def birthday? = kind == :birthday
    # A round birthday: 30, 40, 50, ...
    def round? = birthday? && (years % 10).zero?
  end

  def initialize(today = Date.current)
    @today = today
  end

  def today
    @today_days ||= (all_birthdays + all_jubilees).select(&:today?)
  end

  def birthdays
    all_birthdays.reject(&:today?)
  end

  def jubilees
    all_jubilees.reject(&:today?)
  end

  private
    # The admin account is not a real person, so it has no mærkedage.
    def people
      @people ||= User.where.not(role: :admin).includes(:team, avatar_attachment: :blob).to_a
    end

    def all_birthdays
      @all_birthdays ||= people.filter_map { |user| coming(user, :birthday, user.date_of_birth, BIRTHDAY_DAYS) }
                               .select { |d| d.years.positive? }
                               .sort_by { |d| [ d.days, d.user.name ] }
    end

    def all_jubilees
      @all_jubilees ||= people.filter_map { |user| coming(user, :jubilee, user.start_date, JUBILEE_DAYS) }
                              .select { |d| d.years.positive? && (d.years % JUBILEE_EVERY).zero? }
                              .sort_by { |d| [ d.days, d.user.name ] }
    end

    # The next time the date comes round (today counts), if it is within the next `within` days.
    def coming(user, kind, from, within)
      return if from.nil? || from > @today

      date = on_day(from, @today.year)
      date = on_day(from, @today.year + 1) if date < @today
      days = (date - @today).to_i
      Day.new(user:, kind:, date:, days:, years: date.year - from.year) if days <= within
    end

    # The same day and month in another year. 29 February becomes 28 February when that year has no 29th.
    def on_day(date, year)
      Date.valid_date?(year, date.month, date.day) ? Date.new(year, date.month, date.day) : Date.new(year, 2, 28)
    end
end
