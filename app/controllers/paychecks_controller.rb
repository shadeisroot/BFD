# Løndata: the hours you get paid for, from the call-outs you were on and Andre timer, for a month or a year.
# Everyone sees their own. The admin account is not a person, so admin sees everyone in one table
# and can open one person (?person=ID) to see what they see.
class PaychecksController < ApplicationController
  include PeriodNavigation

  def show
    today = Date.current
    # "maaned" (month, the default) or "aar" (year).
    # Without a year and month in the URL a month opens on last month, the one that is done and gets paid
    # (in January that is December last year). A year opens on this year.
    @mode  = params[:periode] == "aar" ? "aar" : "maaned"
    last_month = today.prev_month
    @year  = (params[:aar].presence || (@mode == "aar" ? today.year : last_month.year)).to_i
    @month = (params[:maaned].presence || last_month.month).to_i.clamp(1, 12)
    range = @mode == "aar" ? Time.zone.local(@year).all_year : Time.zone.local(@year, @month).all_month

    @person = Current.user.admin? ? User.where.not(role: :admin).find_by(id: params[:person]) : Current.user

    # The CSV file for payroll is admin only, and is the table of everyone.
    if request.format.csv?
      return deny_access unless Current.user.admin?

      @person = nil
    end

    if @person
      @paycheck = Paycheck.new(@person, range)
      # The period before, to compare with: last month, or last year.
      before = @mode == "aar" ? Time.zone.local(@year - 1).all_year : Time.zone.local(@year, @month).prev_month.all_month
      @before_hours = Paycheck.new(@person, before).hours
      @months = Paycheck.months(@person, @year)
    else
      @everyone = Paycheck.everyone(range)
    end

    # Team leaders and admin see every Andre timer entry in the period, to change or delete (TimeEntriesController).
    if Current.user.can_manage_incidents_and_drills?
      @entries = TimeEntry.within(range).newest_first.includes(:created_by, participants: { user: :team })
    end

    # Where the ‹ › arrows go (see PeriodNavigation).
    set_period_arrows(today)

    respond_to do |format|
      format.html
      # loendata-2026-11.csv for a month, loendata-2026.csv for a year.
      format.csv do
        name = @mode == "aar" ? "loendata-#{@year}.csv" : "loendata-#{@year}-#{@month.to_s.rjust(2, "0")}.csv"
        send_data Paycheck.to_csv(@everyone), filename: name, type: "text/csv; charset=utf-8"
      end
    end
  end
end
