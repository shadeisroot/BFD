class ApplicationController < ActionController::Base
  include Authentication
  include Authorization
  # Someone who logged in with a one-time code from admin must choose a new password before anything else.
  before_action :require_new_password
  # A new user must then fill in their own address, birthday and mobile.
  before_action :require_profile
  # Pagy: gives every controller the `pagy` method for splitting long lists into pages.
  include Pagy::Method
  # Pagy's own texts ("Forrige", "Næste", "Side") in Danish. It is set per request.
  before_action { Pagy::I18n.locale = "da" }
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private
    def require_new_password
      redirect_to edit_password_change_path if Current.user&.must_change_password?
    end

    def require_profile
      redirect_to edit_profile_completion_path if Current.user&.profile_pending?
    end
end
