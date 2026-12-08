# "Glemt adgangskode?" on the login page. There is no email, so it only says to contact an administrator,
# who can reset the password and give a one-time code (PasswordResetsController).
class PasswordsController < ApplicationController
  allow_unauthenticated_access
  redirect_authenticated_users

  def new
  end
end
