# "Genaktivér", admin only: someone who is fratrådt comes back. Their personal data was deleted, so they start like
# a new user, with a new email and a one-time code, and the old call-outs and hours are still theirs.
class ReturnsController < ApplicationController
  before_action :require_admin
  before_action { @user = User.left.find(params.expect(:user_id)) }

  # GET /users/1/genaktiver/new, shown as a box on top of the page (shared/_dialog)
  def new
  end

  # POST /users/1/genaktiver
  def create
    if @user.come_back(email: params.expect(user: [ :email ])[:email])
      redirect_to @user, flash: { reset_code: @user.issue_first_login_code!, new_user: "genaktiveret" }, status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end
end
