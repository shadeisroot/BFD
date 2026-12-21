# For Løndata.
module PaychecksHelper
  # The month "Måned" opens on from a year: last month when it is in that year (the one that gets paid),
  # January in January, and December for an earlier year.
  def default_paycheck_month(year, today = Date.current)
    return 12 if year < today.year

    today.prev_month.year == year ? today.prev_month.month : today.month
  end

  # The role badges, the same colors as on the call-out list.
  ROLE_BADGES = {
    "Holdleder" => "bg-red-50 text-red-700 ring-red-600/15",
    "Chauffør"  => "bg-sky-50 text-sky-700 ring-sky-600/15",
    "Indsat"    => "bg-slate-100 text-slate-700 ring-slate-900/10",
    "Ej indsat" => "bg-white text-slate-500 ring-slate-500/25"
  }.freeze

  def role_badge(role)
    tag.span(role, class: [ "inline-flex whitespace-nowrap rounded-full px-2.5 py-0.5 text-[12.5px] font-semibold ring-1 ring-inset", ROLE_BADGES.fetch(role) ])
  end

  # Why the hours differ from the call-out's: what each swap meant for this person, e.g. [ "Afløst kl. 02:00 af Rasmus Olsen" ].
  # Empty for someone who wasn't part of a swap.
  def swap_notes(participation)
    participation.incident.swaps.filter_map do |swap|
      if swap.in_user_id == participation.user_id
        "Afløste #{swap.out_user.name} kl. #{swap.clock}"
      elsif swap.out_user_id == participation.user_id
        swap.in_user ? "Afløst kl. #{swap.clock} af #{swap.in_user.name}" : "Tog hjem kl. #{swap.clock}"
      end
    end
  end

  # "3 timer", "1 time", "1,5 timer".
  def hours_label(hours)
    "#{hours_number(hours)} #{hours == 1 ? "time" : "timer"}"
  end

  # The colored label for an Andre timer type. A type not in the list is grey.
  KIND_BADGES = {
    "Møde" => "bg-indigo-50 text-indigo-700 ring-indigo-600/15",
    "Trim" => "bg-rose-50 text-rose-700 ring-rose-600/15",
    "Kursus" => "bg-emerald-50 text-emerald-700 ring-emerald-600/15",
    "Kørsel" => "bg-cyan-50 text-cyan-700 ring-cyan-600/15",
    "Vedligehold" => "bg-amber-50 text-amber-700 ring-amber-600/20"
  }.freeze

  def kind_badge(kind)
    tag.span(kind, class: [ "inline-flex whitespace-nowrap rounded-full px-2.5 py-0.5 text-[12.5px] font-semibold ring-1 ring-inset",
                            KIND_BADGES.fetch(kind, "bg-slate-100 text-slate-600 ring-slate-500/15") ])
  end

  # "4. november 2026"
  def entry_date(date)
    "#{date.day}. #{PeriodsHelper::MONTH_NAMES[date.month - 1]} #{date.year}"
  end

  # 3 or 1,5: whole hours without decimals, and a Danish comma for half hours.
  def hours_number(hours)
    TimeEntryParticipant.tidy(hours).to_s.tr(".", ",")
  end

  # A link to Løndata that keeps the period and the person admin is looking at, and changes what you pass in.
  # E.g. paycheck_link_params(periode: "aar") or paycheck_link_params(person: nil).
  def paycheck_link_params(changes = {})
    current = { periode: (@mode if @mode == "aar"), aar: @year, maaned: (@month if @mode == "maaned"), person: (@person.id if Current.user.admin? && @person) }
    current.merge(changes).compact
  end

  # "Mine udrykninger" for yourself, "Mettes udrykninger" when admin looks at someone.
  # Danish genitive: an apostrophe instead of s after s, x or z ("Rasmus' udrykninger").
  def whose(person)
    return "Mine" if person == Current.user

    first = person.first_name
    first.match?(/[sxz]\z/i) ? "#{first}'" : "#{first}s"
  end

  # "+4 timer mod oktober" / "−2 timer mod 2025", green when up and red when down.
  def compared_to_before(hours, before_hours)
    diff = TimeEntryParticipant.tidy(hours.to_d - before_hours.to_d)
    before = @mode == "aar" ? (@year - 1).to_s : PeriodsHelper::MONTH_NAMES[(@month - 2) % 12]
    tone = diff.positive? ? "text-emerald-700" : (diff.negative? ? "text-red-700" : "text-slate-500")
    safe_join([ tag.span("#{"+" if diff.positive?}#{"−" if diff.negative?}#{hours_number(diff.abs)} timer", class: tone), " mod #{before}" ])
  end
end
