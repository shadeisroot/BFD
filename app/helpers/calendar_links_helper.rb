# The "Tilføj til kalender" buttons on a coming drill.
module CalendarLinksHelper
  OUTLOOK_PERSONAL = "https://outlook.live.com/calendar/0/deeplink/compose"
  OUTLOOK_WORK     = "https://outlook.office.com/owa/"

  # The name on each button, and the small note that helps people pick the right one.
  # apple and file are the same calendar file (DrillCalendar); only the name differs.
  CALENDARS = {
    apple: [ "Apple Kalender", "iPhone og Mac" ],
    google: [ "Google Kalender", "Android og web" ],
    file: [ "Anden kalender", "kalenderfil" ],
    outlook_personal: [ "Outlook – personlig", "outlook.com" ],
    outlook_work: [ "Outlook – arbejde", "Microsoft 365" ]
  }.freeze

  # Which buttons to show, in order. On a phone the first one is that phone's own calendar.
  CALENDAR_ORDER = {
    iphone: %i[ apple google outlook_personal outlook_work ],
    android: %i[ google file outlook_personal outlook_work ],
    computer: %i[ google outlook_personal outlook_work apple ]
  }.freeze

  # :iphone, :android or :computer, from what the browser says it is. An iPad says it is a Mac, so it counts as a computer.
  def calendar_device(user_agent = request.user_agent)
    case user_agent
    when /iPhone|iPod|iPad/ then :iphone
    when /Android/ then :android
    else :computer
    end
  end

  def drill_calendar_url(drill, calendar)
    case calendar
    when :apple, :file then drill_path(drill, format: :ics)
    when :google then google_calendar_url(drill)
    when :outlook_personal then calendar_url(OUTLOOK_PERSONAL, **outlook_params(drill))
    when :outlook_work then calendar_url(OUTLOOK_WORK, path: "/calendar/action/compose", **outlook_params(drill))
    end
  end

  # One button. main: the phone's own calendar, in red. The calendar file opens in the same tab, the websites in a new one.
  def drill_calendar_button(drill, calendar, main: false)
    name, note = CALENDARS.fetch(calendar)
    in_app = calendar.in?(%i[ apple file ])
    tone = main ? "bg-red-600 text-white hover:bg-red-700" : "bg-slate-50 text-slate-800 ring-1 ring-inset ring-slate-200 hover:bg-slate-100 hover:ring-slate-300"

    link_to drill_calendar_url(drill, calendar),
            class: "flex min-h-11 items-center gap-2.5 rounded-xl px-3.5 py-2.5 font-semibold #{tone}",
            **(in_app ? { data: { turbo: false } } : { target: "_blank", rel: "noopener" }) do
      safe_join([
        tag.span(render("drills/calendar_icon", calendar: calendar), class: ("rounded-md bg-white p-1" if main)),
        tag.span(name, class: "flex-1"),
        tag.span(note, class: "text-xs font-medium #{main ? "text-white" : "text-slate-500"}")
      ])
    end
  end

  private

  def google_calendar_url(drill)
    dates = [ drill.held_at, drill.calendar_ends_at ].map { |time| time.utc.strftime("%Y%m%dT%H%M%SZ") }.join("/")
    calendar_url("https://calendar.google.com/calendar/render", action: "TEMPLATE", text: drill.title, dates: dates, location: drill.location)
  end

  def outlook_params(drill)
    { rru: "addevent", subject: drill.title, startdt: drill.held_at.utc.iso8601, enddt: drill.calendar_ends_at.utc.iso8601, location: drill.location }
  end

  def calendar_url(base, **params)
    query = params.compact_blank.map do |key, value|
      encoded = ERB::Util.url_encode(value).gsub("%3A", ":")
      "#{key}=#{encoded}"
    end.join("&")

    "#{base}?#{query}"
  end
end
