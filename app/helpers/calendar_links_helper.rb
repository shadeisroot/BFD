module CalendarLinksHelper
  DEFAULT_DURATION = 1.hour

  OUTLOOK_PERSONAL = "https://outlook.live.com/calendar/0/deeplink/compose"
  OUTLOOK_WORK     = "https://outlook.office.com/owa/"

  def drill_calendar_links(drill)
    starts_at = drill.held_at.utc
    ends_at = (drill.ends_at || drill.held_at + DEFAULT_DURATION).utc
    ends_at = starts_at + DEFAULT_DURATION if ends_at <= starts_at

    google = calendar_url(
      "https://calendar.google.com/calendar/render",
      action: "TEMPLATE",
      text: drill.title,
      dates: "#{starts_at.strftime("%Y%m%dT%H%M%SZ")}/#{ends_at.strftime("%Y%m%dT%H%M%SZ")}",
      location: drill.location
    )

    outlook_common = {
      rru: "addevent",
      subject: drill.title,
      startdt: starts_at.iso8601,
      enddt: ends_at.iso8601,
      location: drill.location
    }

    [
      [ "Google Kalender", google ],
      [ "Outlook – personlig", calendar_url(OUTLOOK_PERSONAL, **outlook_common) ],
      [ "Outlook – arbejde", calendar_url(OUTLOOK_WORK, path: "/calendar/action/compose", **outlook_common) ]
    ]
  end

  # Where each calendar link opens, shown small next to it, so people pick the right one.
  CALENDAR_LINK_NOTES = { "Google Kalender" => "åbner i browseren", "Outlook – personlig" => "outlook.com", "Outlook – arbejde" => "Microsoft 365" }.freeze

  def calendar_link_note(label)
    CALENDAR_LINK_NOTES[label]
  end

  # The service's own small logo: the Google "G" or the Outlook mark.
  def calendar_link_icon(label)
    render "drills/calendar_icon", google: label.start_with?("Google")
  end

  private

  def calendar_url(base, **params)
    query = params.compact_blank.map do |key, value|
      encoded = ERB::Util.url_encode(value).gsub("%3A", ":")
      "#{key}=#{encoded}"
    end.join("&")

    "#{base}?#{query}"
  end
end
