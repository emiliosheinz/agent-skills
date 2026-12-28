# `open`

Commit, push, and open a draft PR.

## Contents

- Step 0 — Preconditions
- Step 1 — Gather context
- Step 2 — Commits
- Step 3 — Capability and screenshots
- Step 4 — Write the body
- Step 5 — Check the draft
- Step 6 — Push and open
- Step 7 — Report
- Failure handling

`open` runs start to finish without asking. The draft status is the gate on
merge, not on history: the commits and the push land before anyone sees the
rendered body.

Never run the project's checks. CI is the check.

Under a Forge auto run, a verb step changes only as its own clause below
says. Steps 0, 1, 3, 4, 5 and 6 key on Forge state `Mode: auto` plus this
repository's row in the state `## Run` table, so a later plain `/pr` on an auto
branch gets them too. Steps 2 and 7 key on the conductor's invocation: the
conductor (`/forge auto`) runs `pr` and passes the slug. A plain `/pr` with no
Forge auto state reads every step exactly as written above and below.
`auto.md` below is the `forge` skill's `references/auto.md`; when `forge` is
not installed, no auto state exists and no clause applies.

## Step 0 — Preconditions

Check all of these before doing any work. Each one fails the whole verb; none
is worked around.

```bash
git rev-parse --show-toplevel                                    # in a repo
git symbolic-ref -q HEAD                                         # not detached
gh auth status                                                   # authenticated
BRANCH=$(git branch --show-current)
BASE=$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name)
git fetch -q origin "$BASE"
git rev-list --count "origin/$BASE..HEAD"                        # commits ahead
git status --porcelain                                           # uncommitted
gh pr view --json number,url,state                               # existing PR
```

| Condition | Response |
|-----------|----------|
| Not a git repository | Stop. Say so. |
| `git symbolic-ref -q HEAD` fails | Stop. HEAD is detached — committing here risks losing the commits. Do not proceed. |
| `gh auth status` fails | Stop. Name `gh auth login` and let the user run it. |
| `gh repo view` reports `no git remotes found` | Stop. The repo has no remote. Same response when every `gh` call fails for lack of network. |
| `$BRANCH` is `$BASE` | **Stop.** Say the change needs a branch, and that the user should create it. Do not create it for them. |
| `gh pr view` returns a PR in any state | **Stop.** Give its URL. Say `open` never updates an existing PR, that changing the body is a manual edit for now, and that `/pr address` handles its review feedback. |
| 0 commits ahead of `origin/$BASE` and nothing uncommitted | Stop. There is no change to open a PR for. |

`gh pr view` resolves the PR for the current branch and exits non-zero when
there is none, which `gh pr list --head` does not do reliably — it matches on
branch name across forks and defaults to open PRs only.

The base branch is read from the remote, never assumed to be `main`.

Under `Mode: auto` (this repository's row): `BASE` is the row's `PR base`, not
the remote default branch. When `PR base` is a stacked parent, push the parent
before the fetch, and only as a fast-forward refspec (no `+`, no `--force`) and
only when the run added no commits to it; a parent that has diverged from its
remote is not pushed, and the failing act is reported at Step 7. The other Step
0 rows apply unchanged. An open PR on the row's `Run branch` is the resume path,
not a stop: push the new commits and write no body, because only the conductor
re-renders the status-and-links block (`auto.md` → *Deliver*). Go to Step 7 with
the push as the only act. A closed or merged PR on it, or an existing PR on any
other branch, still stops.

## Step 1 — Gather context

Read what is available; none is required.

- `git diff "origin/$BASE...HEAD"` plus the working tree. Always use the
  remote-qualified ref: a bare `$BASE` resolves to the local branch, which is
  usually stale and sometimes absent. If the three-dot form fails for want of a
  merge base (a shallow clone), fall back to `git diff "origin/$BASE..HEAD"` and
  say in the report that the base is approximate.
- Commit messages on the branch — they carry intent the diff does not.
- `forge` artifacts, when the change came from a `forge` run, under
  `./.specs/<slug>/`: `state.md`'s door verdict and decisions, `spec.md`'s
  problem statement and blast radius, `design.md`'s architectural risks. Newest
  slug if there are several; ask which if that is ambiguous.
  Under `Mode: auto` (this repository's row), the slug comes from state and
  `pr` never asks which.
- The issue the change came from: `state.md`'s `Issue` field (see
  `forge/templates/state.md`) when the change came from a `forge` run, and any issue
  or ticket reference in a commit message or branch name. Reference each issue once
  in the body with its key and URL. Use a closing keyword only where the host links
  it, for example `Closes #<n>` for an issue in the same GitHub repository.

## Step 2 — Commits

If anything is uncommitted, commit it, without asking.

Never amend an existing commit. Never rewrite history on the branch.

Under the conductor (invoked by `/forge auto`), do not commit. Stop and list the
uncommitted paths in the Step 7 result: the run's commits already passed the
commit guard (`auto.md` → Guards → *Commit guard*), and a change outside them is
not committed unreviewed.

## Step 3 — Capability and screenshots

Both decisions here change what gets written in Step 4, so they come first.

```bash
gh pr create --help | grep -q -- '--attach' && echo attach || echo placeholder
gh repo view --json url    # attachments are GitHub.com and GHEC only
```

Feature-detect `--attach`; do not compare version strings. A `gh` without it
is placeholder-only, as is any host that is neither GitHub.com nor GitHub
Enterprise Cloud.

Only when the change is one a reviewer would want to see: invoke `show-me`
with `surface: markdown` for a screenshot. It returns an absolute path outside
the repo. Carry that path into Step 4 — the body must reference it for `gh` to
rewrite it in place.

With no `--attach` and a captured image, or on an unsupported host, Step 4
writes a placeholder line instead.

Under `Mode: auto` (this repository's row), captures go under the state's
`Scratch:` directory, never into the repository or `/tmp`.

## Step 4 — Write the body

Load [writing-the-body.md](writing-the-body.md) and write the body there. It is
the deliverable.

Write it to a literal path, not a shell variable — shell state does not survive
between tool calls, so `BODY=$(mktemp ...)` in one call is unset in the next.
Use the file-writing tool, not a heredoc:

```
/tmp/pr-body-<branch>.md
```

Under `Mode: auto` (this repository's row), write the body file under
`Scratch:` instead of `/tmp`, and render the body from the delivery brief,
`Scratch:/<repo>-brief.md`, per [writing-the-body.md](writing-the-body.md) →
*Rendering a delivery brief*. The title is still written fresh from the change.

**One line per paragraph, no hard wrapping.** A comment field on GitHub renders a
single newline as a line break, so a body wrapped at 80 columns arrives as ragged
short lines instead of justified prose. Let each paragraph, and each list item, run
as one long line and separate them with a blank line. This applies to the body file
only — every other file this skill touches wraps normally.

**The title** is written fresh from the change, as a short sentence a person
would say. Not the conventional-commit subject — `feat(auth): add token
refresh` is a good commit subject and a poor PR title, and a multi-commit PR has
no single subject to borrow. Same register as the body.

## Step 5 — Check the draft

Do not skip this. Writing the body and judging it are different jobs, and the
second one is the one that gets dropped under pressure.

Run both checks in [writing-the-body.md](writing-the-body.md):

1. **The thirteen patterns.** Walk the table row by row against the draft. Name
   the ones that fire. If any fire, rewrite and walk it again.
2. **The scan test.** Run it per [writing-the-body.md](writing-the-body.md) →
   *Length*, which holds its mechanics.

A draft that has not been through both does not get pushed.

Under `Mode: auto` (this repository's row), two further checks run over the
body before the push, as a backstop to the Deliver pre-pass (`auto.md` →
*Deliver*), and as the only scan when a plain `/pr` renders the brief:

3. **Credential scan.** A credential value in the body is the hard stop
   *credential* (`auto.md` → Guards → *Hard stops*): push and open nothing, and
   report the failing act at Step 7.
4. **Forge-identifier check.** Remove any planning identifier, spec slug or
   `.specs/` path from the body and re-walk the patterns.

## Step 6 — Push and open

```bash
git push -u origin "$BRANCH"

gh pr create \
  --draft \
  --base "$BASE" \
  --title "<title from step 4>" \
  --body-file "/tmp/pr-body-<branch>.md"
```

Under `Mode: auto` (this repository's row), `--body-file` is the body file Step
4 wrote under `Scratch:`.

With `--attach` available and an image captured, add one flag per image, using
the absolute path `show-me` returned:

```bash
  --attach '/abs/path/after.png#what it shows'
```

Always `--draft`. Delete the body file once `gh` has succeeded.

## Step 7 — Report

1. The PR URL.
2. Whether a screenshot placeholder is waiting to be filled, if one is.
3. Whether the base was approximated for a shallow clone, if it was.

Do not paste the body back.

Under the conductor, return a per-act result instead, one entry per act in
order: the stacked parent pushed (sha), the branch pushed (sha), the PR URL, or
the failing act and its error. Add any uncommitted paths Step 2 listed. Never
force-push, merge, mark ready or approve.

## Failure handling

| Failure | Response |
|---------|----------|
| `git push` rejected (branch moved) | Stop. Report it. Do not force-push. |
| `gh pr create` fails | The commits and the push already happened. Report exactly what succeeded and what did not, and give the command to retry. Never silently retry with different arguments. |
| `--attach` rejected despite the Step 3 check | Re-write the body file with a placeholder line, then retry the create without `--attach`. Do not fail the verb over an image. |
