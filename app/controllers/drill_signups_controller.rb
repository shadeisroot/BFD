# Signs the logged-in user up for a drill, or removes them again.
# It always uses Current.user, so you can never sign someone else up.
class DrillSignupsController < ApplicationController
  before_action :set_drill

  # POST /drills/:drill_id/signup
  def create
    if @drill.open_to?(Current.user)
      @drill.drill_participations.find_or_create_by!(user: Current.user)
      redirect_back_or_to drills_path, notice: "Du er tilmeldt."
    else
      redirect_back_or_to drills_path, alert: "Du kan ikke tilmelde dig denne øvelse."
    end
  end

  # DELETE /drills/:drill_id/signup
  def destroy
    if @drill.upcoming?
      @drill.drill_participations.find_by(user: Current.user)&.destroy
      redirect_back_or_to drills_path, notice: "Du er afmeldt."
    else
      redirect_back_or_to drills_path, alert: "Øvelsen er afholdt, så du kan ikke afmelde dig."
    end
  end

  private
    def set_drill
      @drill = Drill.find(params.expect(:drill_id))
    end
end
