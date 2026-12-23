# BFC Intranet

The intranet for the fire brigade in Børkop: call-outs (udrykninger), drills (øvelser), hours (løndata), the crew and the
vehicles. Rails 8.1, PostgreSQL, Tailwind, and Stimulus for the JavaScript. The pages are in Danish, the code in English.

## Run it

```bash
bin/setup            # gems, database, and starts the server on http://localhost:3000
bin/rails db:seed    # example data, development only (or with DEMO_DATA=1). The logins are in db/seeds.rb
bin/dev              # the server
bin/rails tailwindcss:watch   # in a second terminal: rebuilds the styling when you use new Tailwind classes
bin/rails restart    # after a migration or a gem change
```

## Who can do what

| | Medlem | Holdleder | Admin |
|---|---|---|---|
| See call-outs, drills, crew, statistics, scoreboard | ✓ | ✓ | ✓ |
| Change your own profile | ✓ | ✓ | ✓ |
| Pick your own date for a drill, add your own andre timer | ✓ | ✓ | |
| Create and change call-outs and drills, andre timer for everyone | | ✓ | ✓ |
| Users, hold, vehicles, pictures on the Forside, everyone's hours | | | ✓ |

The checks are in `app/controllers/concerns/authorization.rb`. The admin account is not a person in the crew, so it is never
on a call-out or in the lists.

## Where things are

| Page | Address | The rules are in |
|---|---|---|
| Forside | `/` | `MarkedDays` (birthdays and jubilæum), `Slide` |
| Udrykninger | `/incidents` | `Incident`, `IncidentParticipation` |
| Afløsning (step 4 on a call-out) | | `Incident::Relief`, `CrewTimeline`, `IncidentSwap` |
| Øvelser | `/drills` | `Drill`, `DrillTaking`, `DrillAttendance`, `DrillCalendar` |
| Løndata | `/loen` | `Paycheck` |
| Andre timer | `/andre-timer/new` | `TimeEntry`, `TimeEntryParticipant` |
| Statistik | `/statistik` | `Statistics`, `MultiYearStatistics` |
| Scoretavle | `/scoretavle` | `Scoreboard` |
| Mandskab, Min profil, login | `/users`, `/min-profil/edit` | `User`, `Session` |
| Fratrådt, Genaktivér | `/users?vis=fratraadte` | `User::Departure` |
| Hold, Køretøjer | `/hold`, `/koeretoejer` | `Team`, `Vehicle` |

The models in the last column are in `app/models`. Not all of them are tables: `Paycheck`, `Scoreboard`, `Statistics`,
`MultiYearStatistics`, `CrewTimeline`, `DrillTaking`, `DrillCalendar` and `MarkedDays` only work things out.

## Rules worth knowing

- **Hours are not stored as a total.** Løndata, Scoretavle and Statistik add them up each time, so a corrected call-out
  is right everywhere at once.
- **Hours on a call-out:** everyone gets the call-out's aflønning, Ej indsat always gets 2 hours, and someone who was part
  of an afløsning gets the hours written for them (`IncidentParticipation#hours`, and the same rule as SQL in `HOURS_SUM_SQL`).
- **Hours for a drill** come on the day the person takes it: the drill's own day or a date they picked. "Kom ikke" gives none
  until they pick a new date.
- **Call-out numbers** start over at 1 every year.
- **People can change hold.** A call-out remembers the hold they were on at the time.
- **Fratrådt:** when someone leaves, admin marks them as fratrådt. Everything personal except the name is deleted for good,
  and all their call-outs and hours stay. Use `User.crew` for lists and pickers, so they aren't in them, and
  `user.display_name` on anything from the past, so it says "(fratrådt)".
- **Deleting a user** only works for someone without hours. Drills count from the start date, so for a user made by mistake
  with an old start date, set it to today first.
- **Passwords:** there is no email. Admin gives a one-time code, and the person chooses their own password.

## The call-out form

The biggest page. Its scripts are in `app/javascript/controllers`, and they share `app/javascript/lib`:

- Steps 1 and 2, who was there and Indsat or Ej indsat: `crew_controller.js`
- Step 3, who sat where in the truck: `vehicle_seats_controller.js`
- Step 4, afløsning: `swaps_controller.js`

The rules for afløsning are written twice: `app/models/crew_timeline.rb` decides what is saved, and
`app/javascript/lib/crew_timeline.js` shows it while the form is filled in. **Change both.**
`test/models/crew_timeline_test.rb` sends the same call-outs through each and fails if they disagree.

## The look

- `app/helpers/style_helper.rb` – the white card and the red buttons. Use `card_class`, `button_class` and `new_link_to`.
- `app/views/shared/_notice.html.erb` – the green message after saving.
- `app/views/shared/_dialog.html.erb` – a box on top of the page, such as "Marker som fratrådt".
- `config/locales/da.yml` – the error messages and field names in Danish. A new field that can be wrong needs its name here.
- `app/javascript/lib/danish_validation.js` – the browser's own messages on a field ("Må højst være 20.") in Danish.
- `app/helpers/danish_dates_helper.rb` – month and day names, and dates in Danish.
- `app/helpers/teams_helper.rb` – each hold's color.

## Check it

```bash
bin/ci               # everything: style, security, tests and the seeds
bin/rails test       # only the tests (needs Node for the afløsning test)
```

GitHub runs the tests, style and security checks on every pull request.
