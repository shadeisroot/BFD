# "Marker som fratrådt", admin only: the box that says what stays and what is deleted, and then User#leave!.
class DeparturesController < ApplicationController
  before_action :require_admin
  before_action :set_user

  # GET /users/1/fratraadt/new, shown as a box on top of the page (shared/_dialog)
  def new
    # The hours that may not be paid yet: they are gone from Løndata afterwards.
    @unpaid = [ Date.current.prev_month, Date.current ].map do |day|
      [ day, Paycheck.new(@user, day.in_time_zone.all_month).hours ]
    end
    @callouts = @user.incident_participations.count
    @coming_drills = @user.led_drills.upcoming
  end

  # POST /users/1/fratraadt
  def create
    @user.leave!
    redirect_to @user, notice: "#{@user.name} er markeret som fratrådt.", status: :see_other
  end

  private
    def set_user
      @user = User.active.find(params.expect(:user_id))
      deny_access if @user == Current.user # admin would lock themself out
    end
end
