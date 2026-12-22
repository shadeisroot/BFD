# The numbers on the Statistik page for one year: how many call-outs, the hours, how many went out,
# how many were at night or in the weekend, per month, and per weekday and time of day.
#
#   stats = Statistics.new(2026)                 # this year: 1 January until today
#   stats.count            # => 152
#   stats.previous_count   # => 172, the same period last year (nil when last year has no call-outs)
#   stats.grid[0][2]       # => call-outs on a Monday between 06 and 09
#   stats.for_category(14) # => the same numbers, only for Brandalarm
#
# A year that is over is compared with the whole year before. This year is compared with the year before
# up to the same date, so 1 January – 15 December 2026 is compared with 1 January – 15 December 2025.
class Statistics
  # The day is split into 8 slots of 3 hours: 00–03, 03–06 … 21–24.
  SLOT_HOURS = 3
  SLOTS = 24 / SLOT_HOURS
  # Night is 22–06.
  NIGHT_HOURS = [ 22, 23, 0, 1, 2, 3, 4, 5 ].freeze

  # A category in the year. id is nil for the call-outs without one, previous is nil without a year before.
  Category = Data.define(:id, :count, :previous)

  attr_reader :year, :today

  # callouts are the ones to count: all of them, or see for_category.
  def initialize(year, today: Date.current, callouts: Incident.all)
    @year = year
    @today = today
    @callouts = callouts
  end

  def for_category(id)
    self.class.new(year, today: today, callouts: Incident.where(category_id: id))
  end

  # Whether the year is over. This year (and a year after today, which has no call-outs) is not.
  def finished?
    year < today.year
  end

  # The last day counted: 31 December, or today in this year.
  def last_day
    finished? ? Date.new(year, 12, 31) : today
  end

  # The month the year has got to, 1–12. Its bar is drawn lighter while the month is not over.
  def last_month
    last_day.month
  end

  def first_day
    Date.new(year, 1, 1)
  end

  # --- This year ---

  def count
    incidents.size
  end

  # Everyone's hours added up (Ej indsat gets 2, the others the call-out's compensation).
  def hours
    hours_between(first_day, last_day)
  end

  # How many people went out per call-out on average, e.g. 5.0. 0.0 when there are no call-outs.
  def average_crew
    return 0.0 if count.zero?

    (participations.size.to_f / count).round(1)
  end

  # How many different people have been on a call-out.
  def people
    participations.map(&:user_id).uniq.size
  end

  # Call-outs between 22 and 06.
  def night
    incidents.count { |i| NIGHT_HOURS.include?(i.occurred_at.hour) }
  end

  # Call-outs on a Saturday or Sunday.
  def weekend
    incidents.count { |i| i.occurred_at.on_weekend? }
  end

  # A share of the call-outs in whole percent, e.g. percent(night) => 36. 0 when there are no call-outs.
  def percent(part)
    count.zero? ? 0 : (part * 100.0 / count).round
  end

  # The call-outs in each month, January first: [12, 11, 18 …]. Months after today are 0.
  def months
    @months ||= per_month(incidents)
  end

  # The call-outs so far in the year at the end of each month: [12, 23, 41 …],
  # nil for the months after today (the line stops there).
  def running_total
    months.each_with_index.map { |_, i| i < last_month ? months.first(i + 1).sum : nil }
  end

  # Weekday × time of day: 7 rows (Monday first) with 8 slots of 3 hours each.
  def grid
    @grid ||= Array.new(7) { Array.new(SLOTS, 0) }.tap do |rows|
      incidents.each do |i|
        time = i.occurred_at
        rows[(time.wday - 1) % 7][time.hour / SLOT_HOURS] += 1
      end
    end
  end

  # The weekday with the most call-outs, 0 = Monday, and how many. Nil when there are no call-outs.
  def busiest_weekday
    busiest(grid.map(&:sum))
  end

  # The 3-hour slot with the most call-outs, 0 = 00–03, and how many. Nil when there are no call-outs.
  def busiest_slot
    busiest(grid.transpose.map(&:sum))
  end

  # The month with the most call-outs, 0 = January, and how many. Nil when there are no call-outs.
  def busiest_month
    busiest(months)
  end

  # The single day with the most call-outs, and how many: [Date, 4]. The earliest day wins a tie.
  def busiest_day
    incidents.group_by { |i| i.occurred_at.to_date }.min_by { |day, list| [ -list.size, day ] }&.then { |day, list| [ day, list.size ] }
  end

  # Call-outs per week on average over the days counted, e.g. 3.0.
  def per_week
    days = (last_day - first_day).to_i + 1
    (count * 7.0 / days).round(1)
  end

  # The categories with call-outs in the year, most used first, and the ones without a category last.
  def categories
    @categories ||= begin
      before = per_category(previous_range) if previous_year?
      category_counts.map { |id, count| Category.new(id: id, count: count, previous: before && before.fetch(id, 0)) }
                     .sort_by { |category| [ category.id ? 0 : 1, -category.count, category.id.to_i ] }
    end
  end

  # { category_id => call-outs }
  def category_counts
    @category_counts ||= per_category(range)
  end

  # --- The year before ---

  # Whether the year before has any call-outs at all. Without them there is nothing to compare with.
  def previous_year?
    return @previous_year if defined?(@previous_year)

    @previous_year = Incident.where(occurred_at: Time.zone.local(year - 1).all_year).exists?
  end

  # The year before up to the same date (the whole year when this year is over). Nil without call-outs then.
  def previous_count
    @callouts.where(occurred_at: previous_range).count if previous_year?
  end

  def previous_hours
    hours_between(first_day.prev_year, last_day.prev_year) if previous_year?
  end

  # The whole year before, per month. Nil without call-outs then.
  def previous_months
    return unless previous_year?

    @previous_months ||= per_month(@callouts.where(occurred_at: Time.zone.local(year - 1).all_year).select(:occurred_at))
  end

  # The year before at the end of each month (the whole year).
  def previous_running_total
    previous_months&.each_with_index&.map { |_, i| previous_months.first(i + 1).sum }
  end

  # How much higher or lower than the year before, in whole percent: -12. Nil when there is nothing to compare.
  def self.change(now, before)
    return if before.nil? || before.zero?

    ((now - before) * 100.0 / before).round
  end

  private
    def range
      first_day.beginning_of_day..last_day.end_of_day
    end

    def previous_range
      first_day.prev_year.beginning_of_day..last_day.prev_year.end_of_day
    end

    def incidents
      @incidents ||= @callouts.where(occurred_at: range).select(:id, :occurred_at).to_a
    end

    def participations
      @participations ||= IncidentParticipation.joins(:incident).merge(@callouts.where(occurred_at: range)).select(:user_id).to_a
    end

    def hours_between(from, to)
      IncidentParticipation.joins(:incident)
                           .merge(@callouts.where(occurred_at: from.beginning_of_day..to.end_of_day))
                           .pick(IncidentParticipation.hours_sum).to_i
    end

    def per_category(period)
      @callouts.where(occurred_at: period).group(:category_id).count
    end

    def per_month(list)
      Array.new(12, 0).tap { |counts| list.each { |i| counts[i.occurred_at.month - 1] += 1 } }
    end

    # [index, number] of the highest number, the first one on a tie. Nil when everything is 0.
    def busiest(numbers)
      top = numbers.max
      [ numbers.index(top), top ] if top.to_i.positive?
    end
end
