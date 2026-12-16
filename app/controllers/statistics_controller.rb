class StatisticsController < ApplicationController
  # Statistik for one year: ?aar=2025. Without it (e.g. from the sidebar) this year.
  # Everyone can see it.
  def index
    today = Date.current
    first_year = [ Incident.minimum(:occurred_at)&.year || today.year, today.year ].min
    @year = (params[:aar].presence || today.year).to_i.clamp(first_year, today.year)
    @stats = Statistics.new(@year, today: today)

    # Where the ‹ › arrows go. nil = no arrow (before the first call-out's year, or after this year).
    @prev = @year - 1 if @year - 1 >= first_year
    @next = @year + 1 if @year + 1 <= today.year
  end
end
