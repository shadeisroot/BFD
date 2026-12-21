# Løndata: the hours one person gets paid for in a period: from the call-outs they were on, and Andre timer
# (meetings, courses … see TimeEntry). Nothing is stored for this: the call-out hours come from
# IncidentParticipation#hours (the call-out's aflønning, or 2 hours for Ej indsat), so when a call-out or an
# entry is corrected, Løndata follows straight away.
#
#   paycheck = Paycheck.new(user, Time.zone.local(2026, 11).all_month)
#   paycheck.hours        # => 23 (call_out_hours + other_hours)
#   paycheck.by_role      # => { "Holdleder" => { count: 4, hours: 15 }, "Chauffør" => …, "Indsat" => …, "Ej indsat" => … }
require "csv"

class Paycheck
  # The roles on Løndata, in this order. Holdleder wins over Chauffør when the holdleder drove (see role_label).
  ROLES = [ "Holdleder", "Chauffør", "Indsat", "Ej indsat" ].freeze

  attr_reader :user, :range

  # participations: the call-outs, when they are already loaded (Paycheck.everyone loads them for everybody at once).
  # others: the Andre timer, likewise.
  def initialize(user, range, participations: nil, others: nil)
    @user = user
    @range = range
    @participations = participations
    @others = others
  end

  # The person's call-outs in the period, newest first, with the call-out and its swaps loaded.
  def participations
    @participations ||= IncidentParticipation.where(user: user)
                                             .joins(:incident)
                                             .where(incidents: { occurred_at: range })
                                             .includes(incident: { swaps: [ :out_user, :in_user ] })
                                             .order("incidents.occurred_at DESC, incidents.id DESC")
                                             .to_a
  end

  # The person's Andre timer in the period (TimeEntryParticipant), newest first, with the entry and everyone on it
  # loaded (to tell whether the person may change it, TimeEntry#editable_by?).
  def others
    @others ||= TimeEntryParticipant.where(user: user)
                                    .joins(:time_entry).merge(TimeEntry.within(range))
                                    .includes(time_entry: [ :created_by, :participants ])
                                    .order("time_entries.occurred_on DESC, time_entries.id DESC")
                                    .to_a
  end

  def count
    participations.size
  end

  def call_out_hours
    participations.sum(&:hours)
  end

  # 3 or 1.5: whole hours stay whole numbers.
  def other_hours
    TimeEntryParticipant.tidy(others.sum { |o| o.hours.to_d })
  end

  def hours
    TimeEntryParticipant.tidy(call_out_hours + other_hours)
  end

  def by_role
    ROLES.index_with do |role|
      mine = participations.select { |p| p.role_label == role }
      { count: mine.size, hours: mine.sum(&:hours) }
    end
  end

  # Hours in each month of a year, January first: [12, 0, 7, …]. For the chart on Løndata.
  # Both kinds of hours.
  def self.months(user, year)
    paycheck = new(user, Time.zone.local(year).all_year)
    call_outs = paycheck.participations.group_by { |p| p.incident.occurred_at.in_time_zone.month }
    others = paycheck.others.group_by { |o| o.time_entry.occurred_on.month }
    (1..12).map do |month|
      TimeEntryParticipant.tidy(Array(call_outs[month]).sum(&:hours) + Array(others[month]).sum { |o| o.hours.to_d })
    end
  end

  # The columns of the CSV file for payroll (Paycheck.to_csv).
  CSV_HEADERS = [ "Navn", "Mandskabsnr", "Hold", "Udrykninger", *ROLES, "Udrykningstimer", "Andre timer", "Timer" ].freeze

  # The admin's table as a CSV file for payroll: one row per person.
  # Semicolons and a byte order mark at the start, so Danish Excel opens it with columns and æ, ø, å right.
  # Half hours are written with a comma (1,5), as Danish Excel expects.
  def self.to_csv(paychecks)
    "\uFEFF" + CSV.generate(col_sep: ";") do |csv|
      csv << CSV_HEADERS
      paychecks.each do |paycheck|
        user = paycheck.user
        by_role = paycheck.by_role
        csv << [ user.name, user.crew_number, user.team&.name, paycheck.count, *ROLES.map { |role| by_role[role][:count] },
                 *[ paycheck.call_out_hours, paycheck.other_hours, paycheck.hours ].map { |h| h.to_s.tr(".", ",") } ]
      end
    end
  end

  # Everyone in the crew for the admin's table: one Paycheck per person (not the admin account), by name.
  # The call-outs and Andre timer are loaded once for everybody.
  def self.everyone(range)
    rows = IncidentParticipation.joins(:incident).where(incidents: { occurred_at: range }).includes(:incident).to_a.group_by(&:user_id)
    others = TimeEntryParticipant.joins(:time_entry).merge(TimeEntry.within(range)).includes(:time_entry).to_a.group_by(&:user_id)
    User.where.not(role: :admin).includes(:team).order(:name).map do |user|
      new(user, range, participations: rows.fetch(user.id, []), others: others.fetch(user.id, []))
    end
  end
end
