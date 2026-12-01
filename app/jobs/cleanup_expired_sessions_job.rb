class CleanupExpiredSessionsJob < ApplicationJob
  queue_as :default

  def perform(*args)
    Session.expired.delete_all
  end
end
