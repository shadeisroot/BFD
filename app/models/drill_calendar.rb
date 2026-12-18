# A drill as a calendar file (.ics), for Apple Kalender and every calendar without its own "add" link.
# An iPhone shows the event when the file is opened in Safari; an Android phone downloads it first.
# The format is RFC 5545: lines end in CRLF, are at most 75 bytes, and some signs need a backslash.
#
#   DrillCalendar.new(drill, url: "https://…/drills/7").to_ics
class DrillCalendar
  MAX_LINE_BYTES = 75

  def initialize(drill, url:)
    @drill = drill
    @url = url
  end

  def to_ics
    [
      "BEGIN:VCALENDAR",
      "VERSION:2.0",
      "PRODID:-//BFC//Intranet//DA",
      "CALSCALE:GREGORIAN",
      "METHOD:PUBLISH",
      "BEGIN:VEVENT",
      # The same drill always has the same UID, so a calendar can tell that it is the same event.
      "UID:drill-#{@drill.id}@#{URI.parse(@url).host}",
      "DTSTAMP:#{utc(@drill.updated_at)}",
      "DTSTART:#{utc(@drill.held_at)}",
      "DTEND:#{utc(@drill.calendar_ends_at)}",
      "SUMMARY:#{escape(@drill.title)}",
      ("LOCATION:#{escape(@drill.location)}" if @drill.location.present?),
      ("DESCRIPTION:#{escape(@drill.description)}" if @drill.description.present?),
      "URL:#{@url}",
      "END:VEVENT",
      "END:VCALENDAR"
    ].compact.map { |line| fold(line) + "\r\n" }.join
  end

  private
    # In UTC, so the phone shows the right time whatever time zone it is in.
    def utc(time)
      time.utc.strftime("%Y%m%dT%H%M%SZ")
    end

    def escape(text)
      text.gsub(/[\\;,]/) { |sign| "\\#{sign}" }.gsub(/\r\n|\r|\n/, "\\n")
    end

    # A long line continues on the next one, which starts with a space. Counted in bytes, without splitting æ, ø or å.
    def fold(line)
      lines = [ +"" ]
      line.each_char do |char|
        lines << +" " if lines.last.bytesize + char.bytesize > MAX_LINE_BYTES
        lines.last << char
      end
      lines.join("\r\n")
    end
end
