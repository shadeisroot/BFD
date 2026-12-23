module UsersHelper
  # A person's round avatar: their profile photo, or their initials in their team's color when they have none.
  # css sets the size and text, e.g. avatar_tag(user, "h-8 w-8 text-[11px] font-bold").
  # color: the initials' colors (default: the person's team). Other options, like title:, go on the tag.
  # The photo has an empty alt text, because the name is always written next to it.
  # Someone who is fratrådt is always grey.
  def avatar_tag(user, css, color: team_color(user.team, :avatar), **options)
    color = "bg-slate-200 text-slate-500" if user.left?
    if user.avatar?
      image_tag user.avatar, alt: "", class: [ "rounded-full object-cover", css ], loading: "lazy", **options
    else
      tag.span(user.initials, class: [ "grid place-items-center rounded-full", css, color ], **options)
    end
  end

  # "Fratrådt 22-12-2026"
  def left_badge(user, css = "ml-1")
    tag.span("Fratrådt #{user.left_on.strftime("%d-%m-%Y")}",
             class: [ "inline-flex whitespace-nowrap rounded-full bg-slate-100 px-2 py-0.5 text-xs font-semibold text-slate-700 ring-1 ring-inset ring-slate-200", css ])
  end

  # Admin: "Marker som fratrådt" (short: "Fratrådt"), or "Slet" for someone without hours. css is the button's look.
  # Nothing for admin's own account.
  def departure_button(user, with_hours:, css:, short: false)
    return if user == Current.user

    if with_hours
      link_to short ? "Fratrådt" : "Marker som fratrådt", new_user_departure_path(user), data: { turbo_frame: "dialog" }, class: css
    else
      button_to "Slet", user, method: :delete, form: { data: { turbo_frame: "_top" } }, class: [ css, "cursor-pointer" ],
                data: { turbo_confirm: "Slet #{user.name}? Der er ingen timer på personen." }
    end
  end
end
