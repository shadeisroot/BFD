module UsersHelper
  # A person's round avatar: their profile photo, or their initials in their team's color when they have none.
  # css sets the size and text, e.g. avatar_tag(user, "h-8 w-8 text-[11px] font-bold").
  # color: the initials' colors (default: the person's team). Other options, like title:, go on the tag.
  # The photo has an empty alt text, because the name is always written next to it.
  def avatar_tag(user, css, color: team_color(user.team, :avatar), **options)
    if user.avatar?
      image_tag user.avatar, alt: "", class: [ "rounded-full object-cover", css ], loading: "lazy", **options
    else
      tag.span(user.initials, class: [ "grid place-items-center rounded-full", css, color ], **options)
    end
  end
end
