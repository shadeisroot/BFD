# After logging in with a one-time code from admin, the person must choose their own password here
# before they can use the rest of the app (ApplicationController#require_new_password sends them here).
class PasswordChangesController < ApplicationController
  skip_before_action :require_new_password, :require_profile
  before_action :require_pending_change

  MIN_LENGTH = 8

  # GET /ny-adgangskode/edit
  def edit
  end

  # PATCH /ny-adgangskode
  def update
    password = params[:password].to_s
    @error =
      if password.length < MIN_LENGTH then "Adgangskoden skal være mindst #{MIN_LENGTH} tegn."
      elsif password.bytesize > ActiveModel::SecurePassword::MAX_PASSWORD_LENGTH_ALLOWED then "Adgangskoden er for lang."
      elsif password != params[:password_confirmation].to_s then "De to adgangskoder er ikke ens."
      end
    return render(:edit, status: :unprocessable_content) if @error

    Current.user.choose_new_password!(password)
    # Any other session is ended (the reset already did that, but be sure). This one stays logged in.
    Current.user.sessions.where.not(id: Current.session.id).destroy_all
    # A new user goes on to fill in their details; everyone else to the Forside.
    redirect_to (Current.user.profile_pending? ? edit_profile_completion_path : root_path), notice: "Din adgangskode er gemt.", status: :see_other
  end

  private
    def require_pending_change
      redirect_to root_path unless Current.user.must_change_password?
    end
end
