// Runs the form's CrewTimeline (app/javascript/lib/crew_timeline.js) for test/models/crew_timeline_test.rb:
// reads the call-outs as JSON on stdin and writes what the form would show and send as JSON on stdout.
import { readFileSync } from "node:fs"

const source = readFileSync(new URL("../../app/javascript/lib/crew_timeline.js", import.meta.url), "utf8")
const { CrewTimeline } = await import(`data:text/javascript,${encodeURIComponent(source)}`)

const callouts = JSON.parse(readFileSync(0, "utf8"))
console.log(JSON.stringify(callouts.map(({ seats_after, ...callout }) => {
  const picked = clock => seats_after[clock] && new Map(Object.entries(seats_after[clock]).map(([ id, place ]) => [ Number(id), place ]))
  const timeline = new CrewTimeline({ ...callout, seatsAfter: moment => picked(moment.clock) })
  return {
    rows: timeline.rows.map(({ clock, out_user_id, in_user_id, out_hours, in_hours }) => ({ clock, out_user_id, in_user_id, out_hours, in_hours })),
    hours: Object.fromEntries(timeline.totals().map(({ id, hours }) => [ id, hours ])),
    moments: timeline.moments.map(({ clock, places, leader }) => ({ clock, places: Object.fromEntries(places), leader }))
  }
})))
