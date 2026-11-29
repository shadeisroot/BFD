# One image in the slider at the top of the Forside, with a title and a short text over it.
# Admin uploads them on the Forside-billeder page. The Forside shows up to MAX slides, by position.
class Slide < ApplicationRecord
  MAX = 3
  # Images a browser can show. Uploads are shown as they are (no resizing), so big files are refused.
  IMAGE_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_IMAGE_SIZE = 8.megabytes

  has_one_attached :image

  normalizes :title, with: ->(title) { title.squish }
  normalizes :text, with: ->(text) { text.squish.presence }

  validates :title, presence: true, length: { maximum: 60 }
  validates :text, length: { maximum: 150 }
  validates :position, numericality: { only_integer: true, in: 1..MAX }
  validate :image_is_fine
  validate :room_for_another, on: :create

  scope :ordered, -> { order(:position, :id) }

  private
    def image_is_fine
      return errors.add(:image, "skal vælges") unless image.attached?

      errors.add(:image, "skal være JPG, PNG eller WebP") unless image.blob.content_type.in?(IMAGE_TYPES)
      errors.add(:image, "må højst være #{MAX_IMAGE_SIZE / 1.megabyte} MB") if image.blob.byte_size > MAX_IMAGE_SIZE
    end

    def room_for_another
      errors.add(:base, "Der kan højst være #{MAX} billeder. Slet et billede først.") if Slide.count >= MAX
    end
end
