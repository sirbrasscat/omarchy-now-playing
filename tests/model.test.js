const { test } = require("node:test")
const assert = require("node:assert")
const fs = require("node:fs")
const path = require("node:path")

const source = fs.readFileSync(path.join(__dirname, "..", "Model.js"), "utf8").replace(".pragma library", "")
const M = new Function(source + "\nreturn { clean, artUrl, songUrl, parseResult, addToHistory, loadHistory, label }")()

const response = (track) => JSON.stringify({ matches: [{}], track })

test("markup-shaped titles cannot reach a rich-text sink", () => {
  const { track } = M.parseResult(response({
    title: '<img src="https://example.invalid/t">', subtitle: "<b>x</b>\u202e",
  }), 1)
  for (const text of [track.title, track.artist, M.label(track, 120)]) assert.doesNotMatch(text, /[<>\u202e]/)
})

test("only Shazam links and Apple art survive", () => {
  assert.ok(M.songUrl("https://www.shazam.com/track/1/a-song"))
  assert.ok(M.artUrl("https://is1-ssl.mzstatic.com/image/thumb/a/400x400cc.jpg"))
  for (const bad of ["http://www.shazam.com/x", "https://www.shazam.com.evil.test/x", "file:///etc/passwd",
    "https://evil.test/https://www.shazam.com/", "https://www.shazam.com/a b", "-h", 5]) {
    assert.strictEqual(M.songUrl(bad), "")
    assert.strictEqual(M.artUrl(bad), "")
  }
})

test("outcomes", () => {
  assert.strictEqual(M.parseResult('{"nowPlaying":"quiet"}', 1).status, "quiet")
  assert.strictEqual(M.parseResult('{"matches":[]}', 1).status, "nomatch")
  assert.strictEqual(M.parseResult("", 1).status, "error")
  assert.strictEqual(M.parseResult("null", 1).status, "error")
  assert.strictEqual(M.parseResult('{"nowPlaying":"<x>"}', 1).status, "error")
})

test("history dedupes repeats, is bounded, and is revalidated on load", () => {
  let history = []
  for (let i = 0; i < 60; i++) history = M.addToHistory(history, { title: "s" + i, artist: "a", at: i + 1 })
  history = M.addToHistory(history, { title: "s59", artist: "a", at: 99 })
  assert.strictEqual(history.length, 50)
  assert.strictEqual(history[0].at, 99)
  assert.strictEqual(history[1].title, "s58")
  assert.deepStrictEqual(M.loadHistory("{}"), [])
  assert.strictEqual(M.loadHistory('[{"title":"<i>","url":"file:///x"},null]')[0].url, "")
})

test("long text is truncated by character", () => {
  assert.strictEqual(Array.from(M.clean("𝄞".repeat(500))).length, 200)
})
