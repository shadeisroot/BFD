# Several years side by side on the Statistik page ("Flere år"). Each year is a Statistics.
#
#   stats = MultiYearStatistics.new(first_year: 2018, period: 5)   # period nil = every year
#   stats.years.map(&:year)  # => [2022, 2023, 2024, 2025, 2026]
#   stats.count              # => 885
class MultiYearStatistics
  # The number of years to choose between, besides all of them.
  PERIODS = [ 3, 5 ].freeze

  attr_reader :period, :periods

  # first_year is the first year with call-outs. A period that reaches further back shows every year.
  def initialize(first_year:, period: nil, today: Date.current)
    all = (first_year..today.year).to_a
    @periods = PERIODS.select { |n| n < all.size }
    @period = period if @periods.include?(period)
    @today = today
    @year_numbers = @period ? all.last(@period) : all
  end

  # Oldest first. The last one is this year, up to today.
  def years
    @years ||= @year_numbers.map { |year| Statistics.new(year, today: @today) }
  end

  # The years that are over. Averages only count these, so this year does not pull them down.
  def finished_years
    years.select(&:finished?)
  end

  def count
    years.sum(&:count)
  end

  def hours
    years.sum(&:hours)
  end

  # Call-outs per year. Nil until the first year is over.
  def average_count
    finished_years.sum(&:count).fdiv(finished_years.size).round if finished_years.any?
  end

  # The year with the most call-outs (a Statistics), the earliest one on a tie. Nil without call-outs.
  def busiest_year
    years.max_by.with_index { |stats, i| [ stats.count, -i ] } if count.positive?
  end

  # The month that is busiest on average and its call-outs per year: [6, 17.3], 0 = January.
  # Nil until a year with call-outs is over.
  def busiest_month
    return if finished_years.sum(&:count).zero?

    totals = finished_years.map(&:months).transpose.map(&:sum)
    [ totals.index(totals.max), totals.max.fdiv(finished_years.size).round(1) ]
  end

  # The fewest (above 0) and the most call-outs in any month: the lightest and darkest red. Nil without call-outs.
  def month_range
    years.flat_map(&:months).select(&:positive?).minmax
  end

  # The categories and their call-outs in each year, in the same order as years: [[14, [18, 20]], …].
  # Most used first, and the ones without a category (nil) last.
  def categories
    @categories ||= years.flat_map { |stats| stats.category_counts.keys }.uniq
                         .map { |id| [ id, years.map { |stats| stats.category_counts.fetch(id, 0) } ] }
                         .sort_by { |id, counts| [ id ? 0 : 1, -counts.sum, id.to_i ] }
  end
end
