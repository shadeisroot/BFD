# Checks the logged-in user's role. Use it in a controller with before_action, e.g.
#   before_action :require_admin, except: %i[ index show ]
# Authentication (logging in) is in authentication.rb; this file is about what you may do once logged in.
module Authorization
  extend ActiveSupport::Concern

  private
    # Only admins.
    def require_admin
      deny_access unless Current.user.admin?
    end

    # Admins and team leaders.
    def require_leader_or_admin
      deny_access unless Current.user.can_manage_incidents_and_drills?
    end

    # Sends the user back where they came from with a message. Redirecting stops the action from running.
    def deny_access
      redirect_back_or_to root_path, alert: "Det har du ikke adgang til."
    end
end
