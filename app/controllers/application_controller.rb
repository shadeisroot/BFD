class ApplicationController < ActionController::Base
  include Authentication
  include Authorization
  # Pagy: gives every controller the `pagy` method for splitting long lists into pages.
  include Pagy::Method
  # Pagy's own texts ("Forrige", "Næste", "Side") in Danish. It is set per request.
  before_action { Pagy::I18n.locale = "da" }
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes
end
