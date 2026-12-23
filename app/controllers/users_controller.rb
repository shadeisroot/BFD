class UsersController < ApplicationController
  # Everyone can see the crew. Only admins can create, edit and delete users.
  before_action :require_admin, except: %i[ index show ]
  before_action :set_user, only: %i[ show edit update destroy ]
  before_action -> { redirect_to @user if @user.left? }, only: %i[ edit update ] # nothing left to change

  # GET /users
  def index
    @q = User.ransack(params[:q], auth_object: Current.user) # members can't search on address, see User.ransackable_attributes
    @users = @q.result.crew.includes(:team, avatar_attachment: :blob)
    @users = @users.order(:name, :id) if @q.sorts.empty?

    # The Hold buttons: how many people each team has (nil = Uden hold), and ?hold=3 or ?hold=uden shows one team.
    @team_counts = User.crew.group(:team_id).count
    @teams = Team.ordered.where(id: @team_counts.keys)
    @hold = params[:hold].presence
    case @hold
    when "uden" then @users = @users.where(team_id: nil)
    when /\A\d+\z/ then @users = @users.where(team_id: @hold)
    else @hold = nil
    end

    # Admin: who has a one-time code waiting (new users who haven't logged in, and resets), so nobody is forgotten.
    # ?vis=ventende shows only them.
    if Current.user.admin?
      @waiting_count = User.crew.where(must_change_password: true).count
      @waiting_only = params[:vis] == "ventende"
      @users = @users.where(must_change_password: true) if @waiting_only

      # ?vis=fratraadte shows the ones who have left, by name, with how many call-outs each was on.
      @left_count = User.left.count
      if @left_only = params[:vis] == "fratraadte"
        @users = @q.result.left.order(:name, :id)
      end
      # Only someone without hours can be deleted; the others are marked as fratrådt.
      @with_hours = User.with_hours.ids.to_set
    end

    # 20 at a time; Pagy keeps the search, hold and vis in the page links.
    @pagy, @users = pagy(:offset, @users, limit: 20)
    @callouts = IncidentParticipation.where(user_id: @users.map(&:id)).group(:user_id).count if @left_only
  end

  # GET /users/1
  # Next to the details: the person's numbers this year (the same as on the Scoretavle, which everyone can see),
  # their 5 latest call-outs, and their team.
  def show
    @board = Scoreboard.new(Time.current.all_year)
    @year_score = @board.numbers_for(@user) unless @user.admin? # the admin account isn't on the board
    @place = @board.place_of(@user)
    @total_callouts = @user.incident_participations.count
    @latest = @user.incident_participations.joins(:incident).merge(Incident.newest_first)
                   .includes(:incident, :vehicle).limit(5)
    @mates = @user.team ? @user.team.users.with_attached_avatar.order(:name).to_a : []
  end

  # GET /users/new
  def new
    @user = User.new
  end

  # GET /users/1/edit
  def edit
  end

  # POST /users
  def create
    @user = User.new(user_params)
    # Nobody chooses a password for a new user: it starts with a random one nobody knows, and admin gets a
    # one-time code for the person's first login (shown once on the next page, like after a reset).
    @user.password = User.random_password
    # They fill in their own address, birthday and mobile at their first login.
    @user.profile_pending = true

    if @user.save
      code = @user.issue_first_login_code!
      redirect_to @user, flash: { reset_code: code, new_user: "oprettet" }, status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  # PATCH/PUT /users/1
  def update
    if @user.update(user_params)
      redirect_to @user, notice: "#{@user.name} er gemt.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /users/1
  def destroy
    return deny_access if @user == Current.user

    if @user.destroy
      redirect_to users_path, notice: "#{@user.name} er slettet.", status: :see_other
    else
      redirect_to @user, alert: "#{@user.errors.full_messages.to_sentence}.", status: :see_other
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_user
      @user = User.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def user_params
      # No password: new users get a one-time code, and a forgotten password is reset (PasswordResetsController).
      permitted = params.expect(user: [ :name, :address, :phone, :email, :date_of_birth, :start_date, :radio_number, :team_id, :crew_number, :role, :avatar, :remove_avatar ])
      # Nobody can change their own role, even by sending it without the form.
      permitted.delete(:role) if @user.present? && @user == Current.user
      permitted
    end
end
