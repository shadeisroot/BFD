# Hold: the teams on the station. Only admins can see and change them (the sidebar link is admin only too).
# A team has a name, a color and members; its team leaders are the members with the Holdleder role.
# There is no page per team; the list shows everything.
class TeamsController < ApplicationController
  before_action :require_admin
  before_action :set_team, only: %i[ edit update destroy ]

  def index
    @teams = Team.ordered.includes(users: { avatar_attachment: :blob })
    @without_team = User.where(team_id: nil).where.not(role: :admin).with_attached_avatar.order(:name)
    @year_callouts = Incident.where(occurred_at: Time.current.all_year).count # for "89 % af årets 152"

    # This year's numbers per team: call-outs where someone from the team was on, and the team's hours together.
    # By the team people were on at the time of each call-out, so a team keeps its hours when someone changes team.
    # Gives e.g. { 1 => [131, 682] } = team id => [call-outs, hours]
    @stats = IncidentParticipation.joins(:incident)
                                  .where(incidents: { occurred_at: Time.current.all_year })
                                  .where.not(team_id: nil)
                                  .group(:team_id)
                                  .pluck(:team_id, Arel.sql("COUNT(DISTINCT incident_participations.incident_id)"), IncidentParticipation.hours_sum)
                                  .to_h { |team_id, callouts, hours| [ team_id, [ callouts, hours.to_i ] ] }
  end

  def new
    # Suggests the next name and a color no team has yet.
    @team = Team.new(name: "Hold #{Team.count + 1}", color: (Team::COLORS - Team.pluck(:color)).first || Team::COLORS.first)
  end

  def create
    @team = Team.new(team_params)

    if @team.save
      redirect_to teams_path, notice: "#{@team.name} er oprettet."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @team.update(team_params)
      redirect_to teams_path, notice: "#{@team.name} er gemt."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @team.destroy
      redirect_to teams_path, notice: "#{@team.name} er slettet."
    else
      redirect_to edit_team_path(@team), alert: @team.errors.full_messages.to_sentence
    end
  end

  private
    def set_team
      @team = Team.find(params[:id])
    end

    def team_params
      params.expect(team: [ :name, :color, member_ids: [] ])
    end
end
