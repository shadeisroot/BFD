require "test_helper"

# Forside-billeder: admin only. users(:one) Alice is the admin, users(:two) Bob a member.
class SlidesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  def image
    fixture_file_upload("slide.png", "image/png")
  end

  test "only admins can see Forside-billeder, and only admins have it in the sidebar" do
    get slides_url
    assert_response :success
    assert_select "aside a[href=?]", slides_path

    sign_out
    sign_in_as(users(:two))
    get slides_url
    assert_redirected_to root_url
    get root_url
    assert_select "aside a[href=?]", slides_path, count: 0
  end

  test "admin uploads an image with a title and text" do
    assert_difference("Slide.count") do
      post slides_url, params: { slide: { title: "Ny vandtender", text: "Gennemgang i december.", position: 1, image: image } }
    end
    assert_redirected_to slides_url
    slide = Slide.last
    assert slide.image.attached?
    assert_equal "Gennemgang i december.", slide.text
  end

  test "an image is needed" do
    assert_no_difference("Slide.count") do
      post slides_url, params: { slide: { title: "Uden billede", position: 1 } }
    end
    assert_response :unprocessable_entity
  end

  test "the title can be changed without uploading the image again" do
    slide = Slide.create!(title: "Gammel", position: 1, image: image)
    patch slide_url(slide), params: { slide: { title: "Ny" } }
    assert_redirected_to slides_url
    assert_equal "Ny", slide.reload.title
    assert slide.image.attached?
  end

  test "admin deletes an image" do
    slide = Slide.create!(title: "Væk", position: 1, image: image)
    assert_difference("Slide.count", -1) { delete slide_url(slide) }
  end

  test "the slides are on the Forside in their order" do
    Slide.create!(title: "Anden", position: 2, image: image)
    Slide.create!(title: "Første", position: 1, image: image)
    get root_url
    assert_select "[data-controller=slider] figcaption p.text-xl", count: 2
    assert_select "[data-controller=slider] figure:first-child figcaption", /Første/
  end
end
