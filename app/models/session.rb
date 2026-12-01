class Session < ApplicationRecord
  IDLE_TIMEOUT = 30.minutes
  REMEMBER_ME_DURATION = 30.days
  TOUCH_INTERVAL = 1.minute

  belongs_to :user

  scope :expired, -> {
    where(remember_me: false, updated_at: ...IDLE_TIMEOUT.ago)
      .or(where(remember_me: true, created_at: ...REMEMBER_ME_DURATION.ago))
  }

  def expired?
     if remember_me?
       created_at < REMEMBER_ME_DURATION.ago
     else
       updated_at < IDLE_TIMEOUT.ago
     end
   end

  def record_activity
    touch if updated_at < TOUCH_INTERVAL.ago
  end
end
