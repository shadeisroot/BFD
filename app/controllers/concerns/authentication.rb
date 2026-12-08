module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end

    # For pages only meant for people who are logged out (Log ind, Glemt adgangskode). Someone who is already
    # logged in, e.g. after pressing Back right after logging in, goes to the Forside instead of seeing the
    # login form inside the app.
    def redirect_authenticated_users(**options)
      before_action(**options) { redirect_to root_path if authenticated? }
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      return unless cookies.signed[:session_id]

      session = Session.find_by(id: cookies.signed[:session_id])
      return unless session

      if session.expired?
        session.destroy
        cookies.delete(:session_id)
        flash[:alert] = "Du blev logget ud på grund af inaktivitet. Log ind igen."
        nil
      else
        session.record_activity
        session
      end
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.url
      redirect_to new_session_path
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || root_url
    end

    def start_new_session_for(user, remember_me: false)
      user.sessions.create!(
        user_agent: request.user_agent,
        ip_address: request.remote_ip,
        remember_me: remember_me
      ).tap do |session|
        Current.session = session

        cookie = { value: session.id, httponly: true, same_site: :lax }
        cookie[:expires] = Session::REMEMBER_ME_DURATION.from_now if remember_me
        cookies.signed[:session_id] = cookie
      end
    end

    def terminate_session
      Current.session.destroy
      cookies.delete(:session_id)
    end
end
