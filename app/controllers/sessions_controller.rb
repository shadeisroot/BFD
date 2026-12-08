class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  redirect_authenticated_users only: :new
  # Logging out must work while a new password is still waiting to be chosen.
  skip_before_action :require_new_password, :require_profile, only: :destroy
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "For mange forsøg. Vent et par minutter og prøv igen." }

  def new
  end

  def create
    if user = User.authenticate_by(params.permit(:email, :password))
      start_new_session_for user, remember_me: params[:remember_me] == "1"
      redirect_to after_authentication_url
    elsif user = User.authenticate_by_reset_code(email: params[:email], code: params[:password])
      # A one-time code from admin, typed in the password field: log in, then a new password must be chosen.
      start_new_session_for user
      redirect_to edit_password_change_path
    else
      redirect_to new_session_path, alert: "Forkert email eller adgangskode. Prøv igen."
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end
end
