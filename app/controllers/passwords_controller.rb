class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token, only: %i[ edit update ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_password_path, alert: "For mange forsøg. Vent et par minutter og prøv igen." }

  def new
  end

  def create
    if user = User.find_by(email: params[:email])
      PasswordsMailer.reset(user).deliver_later
    end

    redirect_to new_session_path, notice: "Hvis emailen findes, har vi sendt et link til at vælge en ny adgangskode."
  end

  def edit
  end

  def update
    if @user.update(params.permit(:password, :password_confirmation))
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "Din adgangskode er ændret. Log ind med den nye."
    else
      redirect_to edit_password_path(params[:token]), alert: "Adgangskoderne var ikke ens. Prøv igen."
    end
  end

  private
    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token])
    rescue ActiveSupport::MessageVerifier::InvalidSignature
      redirect_to new_password_path, alert: "Linket virker ikke længere. Bed om et nyt herunder."
    end
end
