const { test } = require("node:test")
const assert = require("node:assert")
const fs = require("node:fs")
const path = require("node:path")

// `strings: strings` binds a property to itself, leaving it undefined.
test("no QML property is bound to its own name", () => {
  const root = path.join(__dirname, "..")
  for (const file of fs.readdirSync(root).filter(name => name.endsWith(".qml")))
    assert.doesNotMatch(fs.readFileSync(path.join(root, file), "utf8"), /^\s*(\w+):[ \t]*\1[ \t]*$/m, file)
})
