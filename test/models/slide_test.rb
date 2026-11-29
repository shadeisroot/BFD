require "test_helper"

class SlideTest < ActiveSupport::TestCase
  def slide(**attrs)
    Slide.new(title: "Ny vandtender", position: 1, **attrs).tap do |s|
      s.image.attach(io: file_fixture("slide.png").open, filename: "slide.png", content_type: "image/png") unless attrs.key?(:image)
    end
  end

  test "a slide needs a title and an image" do
    assert slide.valid?
    assert_not slide(title: " ").valid?
    assert slide(image: nil).invalid?
  end

  test "only images are allowed" do
    s = slide(image: nil)
    s.image.attach(io: file_fixture("notes.txt").open, filename: "notes.txt", content_type: "text/plain")
    assert_not s.valid?
    assert_includes s.errors[:image], "skal være JPG, PNG eller WebP"
  end

  test "there can be at most 3 slides" do
    3.times { |i| slide(position: i + 1).save! }
    extra = slide
    assert_not extra.valid?
    assert_match "højst være 3", extra.errors[:base].first
  end

  test "the place is 1 to 3" do
    assert_not slide(position: 4).valid?
  end

  test "an empty text is saved as nothing" do
    assert_nil slide(text: "  ").tap(&:validate).text
  end
end
