class StatisticsController < ApplicationController
  before_action :set_first_year

  # Statistik for one year: ?aar=2025. Without it (e.g. from the sidebar) this year.
  # Everyone can see it.
  def index
    @year = (params[:aar].presence || @today.year).to_i.clamp(@first_year, @today.year)
    @stats = Statistics.new(@year, today: @today)

    # Where the ‹ › arrows go. nil = no arrow (before the first call-out's year, or after this year).
    @prev = @year - 1 if @year - 1 >= @first_year
    @next = @year + 1 if @year + 1 <= @today.year
  end

  # Several years side by side: ?periode=3, 5 (the default) or alle.
  def years
    @stats = MultiYearStatistics.new(first_year: @first_year, period: (params[:periode] || 5).to_i, today: @today)
  end

  private
    # The year of the first call-out. This year when there are none.
    def set_first_year
      @today = Date.current
      @first_year = [ Incident.minimum(:occurred_at)&.year || @today.year, @today.year ].min
    end
end
