class UsersController < ApplicationController
  # Everyone can see the crew. Only admins can create, edit and delete users.
  before_action :require_admin, except: %i[ index show ]
  before_action :set_user, only: %i[ show edit update destroy ]

  # GET /users or /users.json
  def index
    @q = User.ransack(params[:q], auth_object: Current.user) # members can't search on address, see User.ransackable_attributes
    # The admin account is not a person in the crew (like on Hold, Scoretavle and Løndata), so it isn't listed.
    @users = @q.result.where.not(role: :admin).includes(:team, avatar_attachment: :blob)
    @users = @users.order(:name) if @q.sorts.empty?

    # The Hold buttons: how many people each team has (nil = Uden hold), and ?hold=3 or ?hold=uden shows one team.
    @team_counts = User.where.not(role: :admin).group(:team_id).count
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
      @waiting_count = User.where(must_change_password: true).where.not(role: :admin).count
      @waiting_only = params[:vis] == "ventende"
      @users = @users.where(must_change_password: true) if @waiting_only
    end
  end

  # GET /users/1 or /users/1.json
  # Next to the details: the person's numbers this year (the same as on the Scoretavle, which everyone can see),
  # their 5 latest call-outs, and their team.
  def show
    @board = Scoreboard.new(Time.current.all_year)
    @year_score = @board.scores.find { |s| s[:user] == @user } # nil for the admin account, which isn't on the board
    @place = @board.place_of(@user)
    @total_callouts = @user.incident_participations.count
    @latest = @user.incident_participations.joins(:incident).merge(Incident.order(occurred_at: :desc, id: :desc))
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

  # POST /users or /users.json
  def create
    @user = User.new(user_params)
    # Nobody chooses a password for a new user: it starts with a random one nobody knows, and admin gets a
    # one-time code for the person's first login (shown once on the next page, like after a reset).
    @user.password = User.random_password
    # They fill in their own address, birthday and mobile at their first login.
    @user.profile_pending = true

    respond_to do |format|
      if @user.save
        code = @user.issue_first_login_code!
        format.html { redirect_to @user, flash: { reset_code: code, new_user: true }, status: :see_other }
        format.json { render :show, status: :created, location: @user }
      else
        format.html { render :new, status: :unprocessable_content }
        format.json { render json: @user.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH/PUT /users/1 or /users/1.json
  def update
    respond_to do |format|
      if @user.update(user_params)
        format.html { redirect_to @user, notice: "User was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @user }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.json { render json: @user.errors, status: :unprocessable_content }
      end
    end
  end

  # DELETE /users/1 or /users/1.json
  def destroy
    @user.destroy!

    respond_to do |format|
      format.html { redirect_to users_path, notice: "User was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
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
