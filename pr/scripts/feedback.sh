#!/usr/bin/env bash
# Reads, answers and resolves the review feedback on a pull request, through gh.
#
#   feedback.sh fetch <pr>                           outstanding feedback, as JSON
#   feedback.sh wait <pr> <cursor> <until> [quiet]   block until feedback newer than <cursor>
#   feedback.sh reply <pr> <kind> <id> <body-file>   post a marked reply to one item
#   feedback.sh resolve <thread-id>                  resolve a review thread
#
# <pr> is a number or URL. <cursor> is the `cursor` of the last fetch or wait output.
# <until> is a Unix time. [quiet] is seconds without new feedback before giving up.
# <kind> is an item's `kind`: thread, comment or review.
#
# wait prints one line, `new`, `quiet`, `deadline` or `closed`; `new` is followed by the
# feedback JSON holding only the new items.
#
# Replies post as the authenticated user, so each one carries a marker that fetch reads to
# tell them apart from that user's own comments. Post replies through this script only.
#
# Requires bash and an authenticated gh. Exit codes: 0 done, 1 gh failed, 2 bad usage.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
interval=${PR_ADDRESS_INTERVAL:-60}

# ponytail: newest 100 threads, comments and reviews, 100 comments per thread; past that,
# fetch reports `truncated` instead of paginating.
QUERY='query($owner: String!, $repo: String!, $number: Int!) {
  viewer { login }
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      number url state
      reviewThreads(last: 100) {
        pageInfo { hasPreviousPage }
        nodes {
          id isResolved isOutdated path line originalLine
          comments(first: 100) { nodes { id url body createdAt author { login __typename } } }
        }
      }
      comments(last: 100) {
        pageInfo { hasPreviousPage }
        nodes { id url body createdAt author { login __typename } }
      }
      reviews(last: 100) {
        pageInfo { hasPreviousPage }
        nodes { id url body state createdAt: submittedAt author { login __typename } }
      }
    }
  }
}'

usage() {
  sed -n '4,7p' "$0" >&2
  exit 2
}

# Sets pr_url, owner, repo and number from a PR number or URL.
locate() {
  pr_url=$(gh pr view "$1" --json url --jq .url)
  local path=${pr_url#*://*/}
  owner=${path%%/*}
  path=${path#*/}
  repo=${path%%/*}
  number=${pr_url##*/}
}

# Runs the query through feedback.jq, keeping activity newer than $1, then the filter $2.
query() {
  gh api graphql -f query="$QUERY" -f owner="$owner" -f repo="$repo" -F number="$number" \
    --jq "def since: \"$1\"; $(<"$here/feedback.jq") $2"
}

wait_for() {
  local cursor=$1 until=$2 quiet=${3:-} start now out failures=0
  start=$(date +%s)
  while :; do
    # A blip in a three-hour watch is not worth ending it; five in a row is.
    if out=$(query "$cursor" '| if .state != "OPEN" then "closed" elif (.items | length) > 0 then "new\n" + tojson else empty end'); then
      failures=0
      if [ -n "$out" ]; then
        printf '%s\n' "$out"
        return
      fi
    else
      failures=$((failures + 1))
      [ "$failures" -lt 5 ] || exit 1
    fi
    now=$(date +%s)
    if [ "$now" -ge "$until" ]; then
      echo deadline
      return
    fi
    if [ -n "$quiet" ] && [ $((now - start)) -ge "$quiet" ]; then
      echo quiet
      return
    fi
    sleep "$interval"
  done
}

reply() {
  local kind=$1 id=$2 body
  body=$(<"$3")
  case $kind in
    thread)
      gh api graphql \
        -f query='mutation($id: ID!, $body: String!) {
          addPullRequestReviewThreadReply(input: {pullRequestReviewThreadId: $id, body: $body}) { comment { url } }
        }' \
        -f id="$id" -f body="$body"$'\n\n<!-- pr-address -->' \
        --jq .data.addPullRequestReviewThreadReply.comment.url
      ;;
    comment | review)
      printf '%s\n\n<!-- pr-address:replied-to=%s -->\n' "$body" "$id" |
        gh pr comment "$pr_url" --body-file -
      ;;
    *) usage ;;
  esac
}

resolve() {
  gh api graphql \
    -f query='mutation($id: ID!) { resolveReviewThread(input: {threadId: $id}) { thread { isResolved } } }' \
    -f id="$1" --jq .data.resolveReviewThread.thread.isResolved
}

command=${1:-}
[ $# -gt 0 ] && shift
case $command in
  fetch)
    [ $# -eq 1 ] || usage
    locate "$1"
    query "" ""
    ;;
  wait)
    [ $# -eq 3 ] || [ $# -eq 4 ] || usage
    locate "$1"
    wait_for "$2" "$3" "${4:-}"
    ;;
  reply)
    [ $# -eq 4 ] || usage
    locate "$1"
    reply "$2" "$3" "$4"
    ;;
  resolve)
    [ $# -eq 1 ] || usage
    resolve "$1"
    ;;
  *) usage ;;
esac
