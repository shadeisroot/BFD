# "Min profil": every logged-in user can edit their own name, contact info, profile photo and password.
# It always uses Current.user, so there is no id in the URL and you can never edit someone else here.
# Role, team, radio and crew numbers are left out on purpose; only admins change those (in UsersController).
class ProfilesController < ApplicationController
  before_action :set_user

  # GET /min-profil/edit
  def edit
  end

  # PATCH /min-profil
  def update
    if @user.update(profile_params)
      redirect_to edit_profile_path, notice: "Din profil er gemt.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private
    def set_user
      @user = Current.user
    end

    def profile_params
      permitted = params.expect(user: [ :name, :phone, :address, :date_of_birth, :avatar, :remove_avatar, :password, :password_confirmation, :password_challenge ])

      if permitted[:password].blank?
        # Password fields left empty: keep the current password.
        permitted.except(:password, :password_confirmation, :password_challenge)
      else
        # password_challenge is the current password. has_secure_password checks it for us
        # and adds an error if it is wrong, so nobody can change your password from your open laptop.
        permitted
      end
    end
end
