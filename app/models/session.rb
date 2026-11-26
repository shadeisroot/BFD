class Session < ApplicationRecord
  IDLE_TIMEOUT = 30.minutes
  TOUCH_INTERVAL = 1.minute

  belongs_to :user

  def expired?
    updated_at < IDLE_TIMEOUT.ago
  end

  def record_activity
    touch if updated_at < TOUCH_INTERVAL.ago
  end
end
