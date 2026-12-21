// Small helpers for controllers that build HTML.

export function escapeHtml(text) {
  return String(text ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c])
}

export function hiddenField(name, value) {
  const input = document.createElement("input")
  input.type = "hidden"
  input.name = name
  input.value = value ?? ""
  return input
}

// "1 time" / "8 timer"
export function hoursText(n) {
  return `${n} ${n === 1 ? "time" : "timer"}`
}
