# Team colors in one place. Each team picks one of these colors on its Hold page (Team::COLORS has the same keys).
# The classes are written out in full, because Tailwind only includes classes it can find in the files.
module TeamsHelper
  COLORS = {
    "red"     => { name: "Rød",    avatar: "bg-red-100 text-red-700",         badge: "bg-red-50 text-red-700 ring-red-600/15",             dot: "bg-red-700",     border: "border-red-700",     text: "text-red-700" },
    "sky"     => { name: "Blå",    avatar: "bg-sky-100 text-sky-700",         badge: "bg-sky-50 text-sky-700 ring-sky-600/15",             dot: "bg-sky-700",     border: "border-sky-700",     text: "text-sky-700" },
    "emerald" => { name: "Grøn",   avatar: "bg-emerald-100 text-emerald-700", badge: "bg-emerald-50 text-emerald-700 ring-emerald-600/15", dot: "bg-emerald-700", border: "border-emerald-700", text: "text-emerald-700" },
    "amber"   => { name: "Gul",    avatar: "bg-amber-100 text-amber-700",     badge: "bg-amber-50 text-amber-700 ring-amber-600/15",       dot: "bg-amber-600",   border: "border-amber-600",   text: "text-amber-700" },
    "violet"  => { name: "Lilla",  avatar: "bg-violet-100 text-violet-700",   badge: "bg-violet-50 text-violet-700 ring-violet-600/15",    dot: "bg-violet-700",  border: "border-violet-700",  text: "text-violet-700" },
    "pink"    => { name: "Pink",   avatar: "bg-pink-100 text-pink-700",       badge: "bg-pink-50 text-pink-700 ring-pink-600/15",          dot: "bg-pink-700",    border: "border-pink-700",    text: "text-pink-700" },
    "teal"    => { name: "Turkis", avatar: "bg-teal-100 text-teal-700",       badge: "bg-teal-50 text-teal-700 ring-teal-600/15",          dot: "bg-teal-700",    border: "border-teal-700",    text: "text-teal-700" },
    "orange"  => { name: "Orange", avatar: "bg-orange-100 text-orange-700",   badge: "bg-orange-50 text-orange-700 ring-orange-600/15",    dot: "bg-orange-600",  border: "border-orange-600",  text: "text-orange-700" }
  }.freeze

  # People without a team are grey.
  NO_TEAM = { name: "Grå", avatar: "bg-slate-100 text-slate-500", badge: "bg-slate-50 text-slate-600 ring-slate-500/15", dot: "bg-slate-400", border: "border-slate-400", text: "text-slate-500" }.freeze

  # The classes for a team's color. team is a Team, a color key like "red" (the Hold form's color picker), or nil.
  # kind is :avatar (initials circle), :badge ("Hold 1" label), :dot (small square or a bar),
  # :border (a colored edge, e.g. the top of a team column), :text (the team name in its color) or :name ("Rød").
  def team_color(team, kind = :badge)
    key = team.is_a?(Team) ? team.color : team
    COLORS.fetch(key.to_s, NO_TEAM).fetch(kind)
  end

  # "Hold 1", or "Uden hold" for nobody's team.
  def team_label(team)
    team&.name || "Uden hold"
  end
end
