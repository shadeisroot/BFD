# Admin resets someone's password from Rediger bruger (there is no email to send a link with).
# The person is logged out everywhere, their old password stops working, and admin gets a one-time code
# to give them. The code is shown once, on the page admin comes back to; it is never stored in plain text.
class PasswordResetsController < ApplicationController
  before_action :require_admin

  # POST /users/1/nulstil-adgangskode
  def create
    user = User.active.find(params[:user_id])
    # Admin changes their own password on Min profil; resetting it here would lock admin out.
    return deny_access if user == Current.user

    code = user.reset_password!
    # The flash is shown once and then gone, like the code should be. It lives in the encrypted session cookie.
    redirect_to edit_user_path(user, anchor: "adgangskode"), flash: { reset_code: code }, status: :see_other
  end
end
