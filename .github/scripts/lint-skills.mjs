#!/usr/bin/env node
// Lints the skills in this repository with no dependencies.
//
//   node .github/scripts/lint-skills.mjs
//
// Checks that every top-level */SKILL.md has `name` and `description` in its
// frontmatter, and that every relative link in a tracked Markdown file points at
// a file that exists. Prints one `path: message` line per defect.
//
// Exit codes: 0 clean, 1 at least one defect.

import { execFileSync } from "node:child_process"
import { existsSync, readFileSync } from "node:fs"
import { dirname, join } from "node:path"

const REQUIRED_KEYS = ["name", "description"]

const root = execFileSync("git", ["rev-parse", "--show-toplevel"], { encoding: "utf8" }).trim()
const files = execFileSync("git", ["ls-files", "*.md"], { cwd: root, encoding: "utf8" })
  .split("\n")
  .filter(Boolean)

const defects = []

/** Top-level keys between the opening `---` line and the next `---` line. */
function frontmatterKeys(text) {
  const lines = text.split(/\r?\n/)
  if (lines[0].trim() !== "---") return new Set()
  const end = lines.findIndex((line, index) => index > 0 && line.trim() === "---")
  if (end === -1) return new Set()
  return new Set(
    lines
      .slice(1, end)
      .map((line) => line.match(/^([A-Za-z0-9_-]+):/)?.[1])
      .filter(Boolean),
  )
}

/**
 * Lines outside fenced code. A fence closes only on a run of its own character at
 * least as long as the opener, so a four-backtick fence can hold three-backtick lines.
 */
function proseLines(text) {
  const result = []
  let fence = null
  for (const [index, line] of text.split("\n").entries()) {
    const run = line.match(/^[ \t]*(`{3,}|~{3,})(.*)$/)
    if (fence) {
      if (run && run[1][0] === fence[0] && run[1].length >= fence.length && !run[2].trim()) {
        fence = null
      }
      continue
    }
    if (run) {
      fence = run[1]
      continue
    }
    result.push({ number: index + 1, line })
  }
  return result
}

/** Targets a link check skips: other schemes, same-page anchors, placeholders. */
function isExternalOrPlaceholder(target) {
  return (
    /^[A-Za-z][A-Za-z0-9+.-]*:/.test(target) ||
    target.startsWith("#") ||
    target.startsWith("<") ||
    /\{[^}]*\}/.test(target)
  )
}

for (const file of files) {
  const text = readFileSync(join(root, file), "utf8")

  if (/^[^/]+\/SKILL\.md$/.test(file)) {
    const keys = frontmatterKeys(text)
    for (const key of REQUIRED_KEYS) {
      if (!keys.has(key)) defects.push(`${file}: frontmatter is missing '${key}'`)
    }
  }

  for (const { number, line } of proseLines(text)) {
    const withoutCode = line.replace(/(`+)[^`]*?\1/g, "")
    for (const match of withoutCode.matchAll(/\]\((<[^>]*>|[^)\s]+)/g)) {
      const target = match[1]
      if (isExternalOrPlaceholder(target)) continue
      let path
      try {
        path = decodeURI(target.split("#")[0])
      } catch {
        defects.push(`${file}:${number}: malformed link ${target}`)
        continue
      }
      const resolved = path.startsWith("/") ? join(root, path) : join(root, dirname(file), path)
      if (!existsSync(resolved)) defects.push(`${file}:${number}: broken link ${target}`)
    }
  }
}

for (const defect of defects) console.error(defect)
if (defects.length) process.exit(1)
console.log(`OK, ${files.length} files`)
