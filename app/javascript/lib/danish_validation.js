// The small boxes the browser shows on a field that isn't filled in right ("Please fill out this field").
// They follow the browser's language, so this writes them in Danish for everyone, on every form.
// The server checks the same things again; its texts are in config/locales/da.yml.

const danishDate = (value) => {
  const [date, time] = value.split("T")
  return date.split("-").reverse().join("-") + (time ? ` kl. ${time.slice(0, 5)}` : "")
}

// What to write for a field, from its type, its limits and what the browser says is wrong.
export function danishMessage({ type, min, max, validity }) {
  const isDate = type.startsWith("date")

  if (validity.badInput) return isDate ? "Skriv en rigtig dato." : "Skriv et tal."
  if (validity.valueMissing) return isDate ? "Vælg en dato." : "Skal udfyldes."
  if (validity.typeMismatch) return type === "email" ? "Skriv en rigtig email, f.eks. navn@example.dk." : "Er ugyldig."
  if (validity.rangeOverflow) return isDate ? `Må senest være ${danishDate(max)}.` : `Må højst være ${max}.`
  if (validity.rangeUnderflow) return isDate ? `Må tidligst være ${danishDate(min)}.` : `Skal være mindst ${min}.`
  if (validity.stepMismatch) return isDate ? "Skriv en rigtig dato." : "Skriv et helt tal."
  return "Er ugyldig."
}

export function useDanishMessages() {
  document.addEventListener("invalid", ({ target }) => {
    target.setCustomValidity("") // so validity says what is wrong now, not that it had a message before
    target.setCustomValidity(danishMessage(target))
  }, true)

  // A field with a message counts as wrong until the message is gone, so take it away when the field is
  // changed, and before the form is sent (other JavaScript can change a field without an input event).
  document.addEventListener("input", ({ target }) => target.setCustomValidity?.(""), true)
  document.addEventListener("click", ({ target }) => {
    const button = target.closest("button, input[type=submit]")
    if (button?.type === "submit" && button.form) for (const field of button.form.elements) field.setCustomValidity("")
  }, true)
}
