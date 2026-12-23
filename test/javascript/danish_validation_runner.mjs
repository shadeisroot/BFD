// Prints the Danish text for each field sent in as JSON. Used by DanishErrorsTest.
import { readFileSync } from "node:fs"

const source = readFileSync(new URL("../../app/javascript/lib/danish_validation.js", import.meta.url), "utf8")
const { danishMessage } = await import(`data:text/javascript,${encodeURIComponent(source)}`)

console.log(JSON.stringify(JSON.parse(readFileSync(0, "utf8")).map(danishMessage)))
