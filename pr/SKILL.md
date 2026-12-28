---
name: pr
description: >
  Opens a draft pull request whose body a reviewer can scan in under a minute,
  and works through the review feedback on an open one until none is left.
  TRIGGER when: the user asks to open a PR, raise a pull request, submit work
  for review, write a PR body for work that has no PR yet, or says "open a pr",
  "pr this", "ship this for review"; or asks to address, handle, answer or
  resolve review comments on a PR, or to watch a PR for feedback. SKIP for:
  reviewing a PR's code or diff, editing the title or body of a PR that already
  exists, fixing a PR's failing CI checks, writing a commit message alone, or
  pushing a branch without opening a PR.
metadata:
  author: emiliosheinz
  version: 1.2.0
compatibility: >
  Requires `git`, `bash`, and `gh` authenticated against the remote. Screenshot
  attachment needs a `gh` whose `pr create` has `--attach`; without it the body
  carries a placeholder instead.
---

# PR

One verb per invocation. Load its procedure before taking any step.

## Verbs

| Verb | Does | Procedure |
|------|------|-----------|
| `open` | Commit, push, and open a draft PR with a written body. | [references/open.md](references/open.md) |
| `address` | Work through the feedback on the branch's open PR: fix, reply and resolve what may be handled alone, propose the rest to the user, and watch for new feedback for up to three hours. | [references/address.md](references/address.md) |

No verb given: take the one the request asks for, `open` to open a PR,
`address` to handle the feedback on one. The request names neither and the
branch has commits the base does not: assume `open`. `open` chosen and a PR
already exists for the branch: stop, give its URL, and say `open` never updates
an existing PR and `address` handles its feedback. Do not infer a verb absent
from this file.

## The two tests

Every body `open` writes passes both. They are the whole quality bar; there
is no word count and no mandatory section.

1. **A reviewer scans it in under 60 seconds.** Not reads — scans.
2. **The body is never more complex than the fix.** A one-line dependency bump
   cannot earn three paragraphs.

Test 2 is decided from the diff before drafting, and test 1 is re-checked
against the draft. Both procedures are in
[references/writing-the-body.md](references/writing-the-body.md).

## Writing the body

Load [references/writing-the-body.md](references/writing-the-body.md) before
writing any body. There is no template: sections are not mandatory, not fixed
in order, and not named in advance. A change that needs one sentence gets one
sentence.

## Credits

Framing adapted from Dex Horthy's `visual-pr`; views come from this repo's
`show-me`. See [CREDITS.md](CREDITS.md).
