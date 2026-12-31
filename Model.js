.pragma library

// Everything here handles untrusted text: Shazam's response and the history
// file. Nothing leaves these functions without passing clean() or safeUrl().

var HISTORY_LIMIT = 50
var REASONS = ["missing", "nomic", "muted", "quiet", "error"]

function clean(value, limit) {
  if (typeof value !== "string") return ""
  // Control characters and bidi overrides go; angle brackets become look-alikes
  // so no sink can read a title as markup.
  var text = value.replace(/[\u0000-\u001f\u007f-\u009f\u200e\u200f\u202a-\u202e\u2066-\u2069]/g, " ")
    .replace(/</g, "\u2039").replace(/>/g, "\u203a")
    .replace(/\s+/g, " ").trim()
  return truncate(text, limit || 200)
}

function truncate(text, limit) {
  var chars = Array.from(text)
  return chars.length > limit ? chars.slice(0, limit - 1).join("") + "\u2026" : text
}

function safeUrl(value, hostPattern) {
  if (typeof value !== "string" || value.length > 600) return ""
  var match = /^https:\/\/([a-z0-9.-]+)\/[A-Za-z0-9\-._~\/%?=&+,:]*$/.exec(value)
  return match && hostPattern.test(match[1]) ? value : ""
}

function artUrl(value) { return safeUrl(value, /^[a-z0-9-]+\.mzstatic\.com$/) }
function songUrl(value) { return safeUrl(value, /^www\.shazam\.com$/) }

function track(title, artist, album, art, url, at) {
  var name = clean(title)
  if (!name) return null
  return { title: name, artist: clean(artist), album: clean(album),
    art: artUrl(art), url: songUrl(url), at: Number(at) > 0 ? Number(at) : 0 }
}

function albumOf(data) {
  var sections = Array.isArray(data.sections) ? data.sections : []
  for (var i = 0; i < sections.length; i++) {
    var rows = sections[i] && Array.isArray(sections[i].metadata) ? sections[i].metadata : []
    for (var j = 0; j < rows.length; j++)
      if (rows[j] && rows[j].title === "Album") return rows[j].text
  }
  return ""
}

// -> { status: "match", track } or { status: <reason> | "nomatch" }
function parseResult(output, now) {
  var data
  try { data = JSON.parse(output) } catch (e) { return { status: "error" } }
  if (!data || typeof data !== "object") return { status: "error" }
  if (REASONS.indexOf(data.nowPlaying) !== -1) return { status: data.nowPlaying }
  var found = data.track
  if (!found || typeof found !== "object")
    return { status: Array.isArray(data.matches) && data.matches.length === 0 ? "nomatch" : "error" }
  var images = found.images || {}
  var result = track(found.title, found.subtitle, albumOf(found), images.coverart, found.url, now)
  return result ? { status: "match", track: result } : { status: "nomatch" }
}

function sameSong(a, b) { return !!a && !!b && a.title === b.title && a.artist === b.artist }

// Newest first; a song heard again straight away refreshes its entry.
function addToHistory(history, entry) {
  var rest = history.length && sameSong(history[0], entry) ? history.slice(1) : history
  return [entry].concat(rest).slice(0, HISTORY_LIMIT)
}

function loadHistory(text) {
  var data
  try { data = JSON.parse(text) } catch (e) { return [] }
  if (!Array.isArray(data)) return []
  var out = []
  for (var i = 0; i < data.length && out.length < HISTORY_LIMIT; i++) {
    var row = data[i] || {}
    var entry = track(row.title, row.artist, row.album, row.art, row.url, row.at)
    if (entry) out.push(entry)
  }
  return out
}

function label(entry, limit) {
  if (!entry) return ""
  return truncate(entry.artist ? entry.title + " \u00b7 " + entry.artist : entry.title, limit)
}
