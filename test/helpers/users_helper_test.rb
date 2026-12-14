require "test_helper"

class UsersHelperTest < ActionView::TestCase
  include TeamsHelper

  test "avatar_tag shows the initials in the team's color without a photo" do
    user = users(:two)
    html = avatar_tag(user, "h-8 w-8")
    assert_includes html, ">#{user.initials}</span>"
    assert_includes html, team_color(user.team, :avatar)
  end

  test "avatar_tag shows the photo when there is one" do
    user = users(:two)
    user.avatar.attach(io: file_fixture("slide.png").open, filename: "slide.png", content_type: "image/png")
    html = avatar_tag(user, "h-8 w-8", title: "Bob")
    assert_match %r{<img[^>]+alt=""}, html
    assert_includes html, "rounded-full object-cover h-8 w-8"
    assert_includes html, 'title="Bob"'
  end
end
