// Who is on the call-out, from steps 1 and 2 on the form (crew_controller.js): the visible rows, and each one's role.
export function pickedCrew(form) {
  return [ ...form.querySelectorAll("[data-crew-target='row']:not([hidden])") ].map(row => {
    const fixed = row.querySelector("[data-crew-target='fixedRole']")
    return { id: Number(row.dataset.userId), role: fixed.hidden ? row.querySelector("select").value : "leader" }
  })
}
