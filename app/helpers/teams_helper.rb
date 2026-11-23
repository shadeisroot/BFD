# Team colors in one place. Every team number gets a color automatically:
# team 1 takes the first color, team 2 the second, and so on. After the last color it starts over.
# The classes are written out in full, because Tailwind only includes classes it can find in the files.
module TeamsHelper
  TEAM_COLORS = [
    { avatar: "bg-red-100 text-red-700",         badge: "bg-red-50 text-red-700 ring-red-600/15",                 dot: "bg-red-700", border: "border-red-700", text: "text-red-700" },
    { avatar: "bg-sky-100 text-sky-700",         badge: "bg-sky-50 text-sky-700 ring-sky-600/15",                 dot: "bg-sky-700", border: "border-sky-700", text: "text-sky-700" },
    { avatar: "bg-emerald-100 text-emerald-700", badge: "bg-emerald-50 text-emerald-700 ring-emerald-600/15",     dot: "bg-emerald-700", border: "border-emerald-700", text: "text-emerald-700" },
    { avatar: "bg-amber-100 text-amber-700",     badge: "bg-amber-50 text-amber-700 ring-amber-600/15",           dot: "bg-amber-600", border: "border-amber-600", text: "text-amber-700" },
    { avatar: "bg-violet-100 text-violet-700",   badge: "bg-violet-50 text-violet-700 ring-violet-600/15",        dot: "bg-violet-700", border: "border-violet-700", text: "text-violet-700" },
    { avatar: "bg-pink-100 text-pink-700",       badge: "bg-pink-50 text-pink-700 ring-pink-600/15",              dot: "bg-pink-700", border: "border-pink-700", text: "text-pink-700" },
    { avatar: "bg-teal-100 text-teal-700",       badge: "bg-teal-50 text-teal-700 ring-teal-600/15",              dot: "bg-teal-700", border: "border-teal-700", text: "text-teal-700" },
    { avatar: "bg-orange-100 text-orange-700",   badge: "bg-orange-50 text-orange-700 ring-orange-600/15",        dot: "bg-orange-600", border: "border-orange-600", text: "text-orange-700" }
  ].freeze

  # People without a team (or a team that isn't a number) are grey.
  NO_TEAM = { avatar: "bg-slate-100 text-slate-500", badge: "bg-slate-50 text-slate-600 ring-slate-500/15", dot: "bg-slate-400", border: "border-slate-400", text: "text-slate-500" }.freeze

  # kind is :avatar (initials circle), :badge ("Team 1" label), :dot (small square),
  # :border (a colored edge, e.g. the top of a team column) or :text (the team name in its color).
  def team_color(team_number, kind = :badge)
    number = team_number.to_s.to_i
    return NO_TEAM.fetch(kind) if number <= 0

    TEAM_COLORS[(number - 1) % TEAM_COLORS.size].fetch(kind)
  end
end
