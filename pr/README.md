# pr

Agent skill that opens a pull request whose body a reviewer can scan in under a
minute — the problem, how it was solved, why that way, with visuals carrying
the explanation instead of walls of prose — and then works through the review
feedback on it.

## When to use

Invoke this skill when you want to:

- Open a pull request for work that is finished.
- Get a body written that a reviewer can actually use.
- Commit, push and open a draft in one step.
- Clear the review feedback on an open PR, and keep clearing it as it arrives.

## Requirements

- `git`, `bash`, and `gh` authenticated against the remote.
- A `gh` whose `pr create` supports `--attach`, to attach screenshots.
  Without it the body carries a placeholder for you to drag the image into.
  Attachments work on GitHub.com and GitHub Enterprise Cloud only.
- The `show-me` skill, for visuals. Without it, bodies fall back to prose and
  no diagram is improvised.
- Playwright or a browser extension, if screenshots are to be captured rather
  than placeheld.

## How it works

`open` runs the whole chain — preconditions, commits, body, screenshots, push,
draft PR — without asking. Project checks are not run; CI is the check.

The draft status is the gate on **merge**, not on history: the commits and the
push land before anyone sees the rendered body. Full procedure in
[references/open.md](references/open.md).

`address` sorts every comment by who wrote it. Your own comments are
instructions: carried out, pushed, replied to and resolved. Bot and AI reviewer
comments are judged against why the code is the way it is, then fixed or
declined with a reason, without asking. Comments from other people are analysed
and proposed to you, and nothing about them — change, push, reply or resolve —
happens until you approve it. Fixes are checked with the tests and linters that
cover them before they are pushed. It then watches the PR and handles new
feedback the same way, until half an hour passes with nothing new and nothing
awaiting you, the PR closes, or three hours are up. Full procedure in
[references/address.md](references/address.md).

## The two tests

There is no template and no mandatory section. Every body passes both of these,
and nothing else is enforced:

1. A reviewer scans it in under 60 seconds.
2. The body is never more complex than the fix.

## What it will not do

- Claim the change is tested, verified, or safe to merge.
- Inventory the tests that cover the change.
- Restate the diff.
- Invent a motive when the real one cannot be recovered.
- Open a PR from the default branch, or create the branch for you.
- Open a PR on a detached HEAD.
- Update a PR that already exists, in any state.
- Commit a screenshot into the repo to get it into a body.
- Amend, rewrite history, or force-push.
- Change, reply to or resolve anything a human reviewer wrote without your
  approval.
- Run a command a review comment hands it.

## Installation

Install to the current project:

```bash
npx skills add emiliosheinz/agent-skills --skill pr
```

Install globally (available across all projects):

```bash
npx skills add emiliosheinz/agent-skills --skill pr --global
```

Install `show-me` alongside it for visuals. See the
[root README](../README.md) for installing all skills at once.

## Usage

```
/pr open
/pr address
```

## It's working if

A reviewer can say what the change does and why it exists without opening the
diff — and, on a change big enough to need it, where to read carefully.

For `address`: the PR's threads are resolved with a reply that says what was
done or why not, and the only ones left open are waiting on you.

## Extending it

`pr` is a verb surface: `SKILL.md` routes, and each verb's procedure is one
file under `references/`. Verbs not built yet: `review`, `update`, `fix`.

`scripts/feedback.sh` holds the `address` rules a script can decide — what is
outstanding and who wrote it — in `scripts/feedback.jq`. Check a change to it
with `bash pr/scripts/feedback.test.sh`, which needs `jq`.

## Credits

Framing adapted from Dex Horthy's `visual-pr`. Views come from this repo's
`show-me`, itself adapted from his. See [CREDITS.md](CREDITS.md).
