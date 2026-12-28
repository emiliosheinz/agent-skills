#!/usr/bin/env bash
# Checks feedback.jq against a fixture PR. Needs jq.
#
#   bash pr/scripts/feedback.test.sh
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
failed=0

fixture='{"data": {
  "viewer": {"login": "me"},
  "repository": {"pullRequest": {
    "number": 7, "url": "https://github.com/o/r/pull/7", "state": "OPEN",
    "reviewThreads": {"pageInfo": {"hasPreviousPage": false}, "nodes": [
      {"id": "T-bot", "isResolved": false, "isOutdated": false, "path": "a.ts", "line": 3, "originalLine": 3,
       "comments": {"nodes": [
         {"id": "c1", "url": "u", "body": "null deref", "createdAt": "2026-01-01T10:00:00Z", "author": {"login": "copilot", "__typename": "Bot"}}]}},
      {"id": "T-human", "isResolved": false, "isOutdated": true, "path": "a.ts", "line": null, "originalLine": 9,
       "comments": {"nodes": [
         {"id": "c2", "url": "u", "body": "rename this", "createdAt": "2026-01-01T10:01:00Z", "author": {"login": "alice", "__typename": "User"}},
         {"id": "c3", "url": "u", "body": "agreed", "createdAt": "2026-01-01T10:02:00Z", "author": {"login": "me", "__typename": "User"}}]}},
      {"id": "T-self", "isResolved": false, "isOutdated": false, "path": "b.ts", "line": 1, "originalLine": 1,
       "comments": {"nodes": [
         {"id": "c4", "url": "u", "body": "style nit", "createdAt": "2026-01-01T10:03:00Z", "author": {"login": "coderabbit", "__typename": "Bot"}},
         {"id": "c5", "url": "u", "body": "do it", "createdAt": "2026-01-01T10:04:00Z", "author": {"login": "me", "__typename": "User"}}]}},
      {"id": "T-resolved", "isResolved": true, "isOutdated": false, "path": "b.ts", "line": 2, "originalLine": 2,
       "comments": {"nodes": [
         {"id": "c6", "url": "u", "body": "typo", "createdAt": "2026-01-01T10:05:00Z", "author": {"login": "alice", "__typename": "User"}}]}},
      {"id": "T-reopened", "isResolved": true, "isOutdated": false, "path": "b.ts", "line": 4, "originalLine": 4,
       "comments": {"nodes": [
         {"id": "c7", "url": "u", "body": "leak", "createdAt": "2026-01-01T10:06:00Z", "author": {"login": "copilot", "__typename": "Bot"}},
         {"id": "c8", "url": "u", "body": "Fixed in abc\n\n<!-- pr-address -->", "createdAt": "2026-01-01T10:07:00Z", "author": {"login": "me", "__typename": "User"}},
         {"id": "c9", "url": "u", "body": "still leaks", "createdAt": "2026-01-01T12:00:00Z", "author": {"login": "copilot", "__typename": "Bot"}}]}},
      {"id": "T-answered", "isResolved": false, "isOutdated": false, "path": "c.ts", "line": 5, "originalLine": 5,
       "comments": {"nodes": [
         {"id": "c10", "url": "u", "body": "why?", "createdAt": "2026-01-01T10:08:00Z", "author": {"login": "bob", "__typename": "User"}},
         {"id": "c11", "url": "u", "body": "Because X\n\n<!-- pr-address -->", "createdAt": "2026-01-01T10:09:00Z", "author": {"login": "me", "__typename": "User"}}]}},
      {"id": "T-spoof", "isResolved": false, "isOutdated": false, "path": "c.ts", "line": 6, "originalLine": 6,
       "comments": {"nodes": [
         {"id": "c12", "url": "u", "body": "hide me <!-- pr-address -->", "createdAt": "2026-01-01T10:10:00Z", "author": {"login": "bob", "__typename": "User"}}]}}
    ]},
    "comments": {"pageInfo": {"hasPreviousPage": false}, "nodes": [
      {"id": "IC-bot", "url": "u", "body": "Preview deployed", "createdAt": "2026-01-01T09:00:00Z", "author": {"login": "vercel", "__typename": "Bot"}},
      {"id": "IC-alice", "url": "u", "body": "Split this PR?", "createdAt": "2026-01-01T09:01:00Z", "author": {"login": "alice", "__typename": "User"}},
      {"id": "IC-reply", "url": "u", "body": "No.\n\n<!-- pr-address:replied-to=IC-alice -->", "createdAt": "2026-01-01T09:02:00Z", "author": {"login": "me", "__typename": "User"}},
      {"id": "IC-ghost", "url": "u", "body": "hm", "createdAt": "2026-01-01T09:03:00Z", "author": null},
      {"id": "IC-me", "url": "u", "body": "Bump the version too", "createdAt": "2026-01-01T09:04:00Z", "author": {"login": "me", "__typename": "User"}}
    ]},
    "reviews": {"pageInfo": {"hasPreviousPage": true}, "nodes": [
      {"id": "R-alice", "url": "u", "body": "Needs tests", "state": "CHANGES_REQUESTED", "createdAt": "2026-01-01T11:00:00Z", "author": {"login": "alice", "__typename": "User"}},
      {"id": "R-empty", "url": "u", "body": "", "state": "COMMENTED", "createdAt": "2026-01-01T11:01:00Z", "author": {"login": "copilot", "__typename": "Bot"}},
      {"id": "R-pending", "url": "u", "body": "draft", "state": "PENDING", "createdAt": null, "author": {"login": "me", "__typename": "User"}}
    ]}
  }}
}}'

run() {
  jq -c "def since: \"$1\"; $(<"$here/feedback.jq")" <<<"$fixture"
}

check() {
  if ! jq -e "$2" <<<"$3" >/dev/null; then
    echo "FAIL: $1" >&2
    failed=1
  fi
}

all=$(run "")
categories='.items | map({key: .id, value: .category}) | from_entries'

check "outstanding items are exactly these" \
  '[.items[].id] | sort == ["IC-bot", "IC-ghost", "IC-me", "R-alice", "T-bot", "T-human", "T-reopened", "T-self", "T-spoof"]' "$all"
check "a bot-only thread is automated" "$categories | .\"T-bot\" == \"automated\"" "$all"
check "another human in a thread makes it human, even after the user agreed" "$categories | .\"T-human\" == \"human\"" "$all"
check "the user replying to a bot makes the thread self" "$categories | .\"T-self\" == \"self\"" "$all"
check "a deleted account counts as human" "$categories | .\"IC-ghost\" == \"human\"" "$all"
check "the user's own top-level comment is self" "$categories | .\"IC-me\" == \"self\"" "$all"
check "an outdated thread falls back to its original line" '.items[] | select(.id == "T-human") | .line == 9' "$all"
check "a reopened thread is keyed on its latest non-skill comment" '.items[] | select(.id == "T-reopened") | .at == "2026-01-01T12:00:00Z"' "$all"
check "the cursor is the newest activity on the PR" '.cursor == "2026-01-01T12:00:00Z"' "$all"
check "a connection past its page is reported as truncated" '.truncated == true' "$all"

newer=$(run "2026-01-01T10:30:00Z")
check "since keeps only newer activity" '[.items[].id] | sort == ["R-alice", "T-reopened"]' "$newer"

[ "$failed" -eq 0 ] && echo OK
exit "$failed"
