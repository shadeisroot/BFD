# A new user's first login, step 2 of 2 (after choosing a password): admin only gave name, email, start date and
# role, so the person fills in their own address, birthday and mobile here, and radio and crew numbers if they know
# them. Until it's done, every other page sends them here (ApplicationController#require_profile).
class ProfileCompletionsController < ApplicationController
  skip_before_action :require_profile
  before_action :set_user
  before_action :require_pending

  # GET /dine-oplysninger/edit
  def edit
  end

  # PATCH /dine-oplysninger
  def update
    @user.assign_attributes(params.expect(user: [ :address, :phone, :date_of_birth, :radio_number, :crew_number ]))
    @user.profile_pending = false

    if @user.save(context: :profile_completion)
      redirect_to root_path, notice: "Velkommen, #{@user.first_name}! Dine oplysninger er gemt.", status: :see_other
    else
      @user.profile_pending = true
      render :edit, status: :unprocessable_content
    end
  end

  private
    def set_user
      @user = Current.user
    end

    def require_pending
      redirect_to root_path unless @user.profile_pending?
    end
end
