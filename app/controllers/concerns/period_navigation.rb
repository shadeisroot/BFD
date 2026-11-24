# The ‹ › arrows on pages with Måned / År: the scoreboard and Udrykningskort.
# Uses @mode ("maaned", "aar" or "alle"), @year and @month, and sets @prev and @next
# to the URL params for the period before and after, or nil where there is nothing to see:
# before the month or year of the first call-out, or after this month or year. "alle" has no arrows.
module PeriodNavigation
  extend ActiveSupport::Concern

  private
    def set_period_arrows(today = Date.current)
      first_day = Incident.minimum(:occurred_at)&.to_date || today

      case @mode
      when "maaned"
        current = Date.new(@year, @month, 1)
        prev_month = current.prev_month
        next_month = current.next_month
        @prev = { aar: prev_month.year, maaned: prev_month.month } if prev_month >= first_day.beginning_of_month
        @next = { aar: next_month.year, maaned: next_month.month } if next_month <= today.beginning_of_month
      when "aar"
        @prev = { aar: @year - 1 } if @year - 1 >= first_day.year
        @next = { aar: @year + 1 } if @year + 1 <= today.year
      end
    end
end
