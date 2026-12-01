---
name: create-and-monitor-pr
description: Submit a GitHub PR from the existing worktree under repository rules and monitor its review. Use when asked to create, submit, publish, or monitor a PR; preserve the user's control over review-driven pushes.
---

# Create and Monitor a PR

Submit the requested commits with Git and `gh`, then monitor review. Use the
existing worktree; do not create or switch worktrees for submission.

## Resolve repository rules and authorization

Read applicable repository instructions and its git/PR workflow before any
mutation. The repository owns ticket requirements, local and remote branch names,
PR title format, base branch, template, draft status, labels, and required checks.
Do not impose a competing naming scheme or draft policy from this skill.

Preserve the user's existing authorization. A request to submit work authorizes
the in-scope submission. During monitoring, prepare and verify review fixes locally
unless the user has also authorized committing or pushing those fixes. If the user
asks to review changes first, wait for that review. Do not request a second
confirmation for a push already authorized within the same scope.

Treat `do-not-review` as a hard stop for review and merge work. Check current
labels before requesting review and before review-driven PR updates. If present,
report the PR's status and stop review work; do not remove the label to proceed.
For a validation-only PR, follow repository intent-label rules and do not start
review monitoring while the label is present.

## Prepare the submission

1. Inspect current branch, status, remotes, upstream, recent commits, the proposed
   diff, and any existing PR. Reuse the intended PR; avoid duplicate submissions.
2. Resolve the commits in scope. Default to `HEAD` only when the request supports
   that choice. Include uncommitted changes only when they are in scope and
   committing them is authorized; leave unrelated work untouched. Ask only when
   the intended submission cannot be determined from context.
3. Resolve any required ticket, compliant branch/ref names, PR title, base, and
   draft status from repository rules and the user's request. Preserve an existing
   valid branch and upstream. Do not rename branches solely to match the worktree
   directory or a naming convention invented by this skill.
4. If repository rules are silent, use the existing branch name, infer the title
   from the selected work, and use the default base or the parent for a known
   stack. Open as a draft unless the user requests a ready PR. Keep draft status
   on an existing PR unless a change is authorized.
5. Run the required relevant checks, commit if authorized, and push the selected
   work to the resolved remote ref. Set an upstream when needed. Verify the
   resulting remote branch and commit rather than assuming the push succeeded.

## Build the PR body

Use the repository's selected template, normally `.github/pull_request_template.md`.
Preserve its intended structure and fill sections with the actual problem,
resulting behavior, ticket, and verification. For an inapplicable field, explain
why. Do not claim checks passed unless they ran. If there is no template, use a
short summary and validation section. For CLI submission, write the body to a
temporary file and pass `--body-file` to preserve newlines and literal text.

## Create the PR and request review

1. Create or update the intended PR with explicit title, base, head, and body.
   Include `--draft` when the resolved policy calls for a draft. Do not duplicate
   an existing PR or change its readiness as a side effect of an update.
2. Verify the PR URL, head, base, draft state, and labels with `gh pr view`.
   Apply repository-required intent labels before any review request.
3. If review is authorized and no blocking label is present, request Codex review
   with a comment whose entire body is `@codex review`. Check for an existing
   review of the current head first so the request is not duplicated.
4. Record existing review/comment IDs and the current head, then monitor for new
   feedback. Do not run another skill's automatic fix-and-push loop unless that
   mode is authorized for this task.

## Monitor review

Poll approximately every 30 seconds while this task is running. Inspect reviews,
comments, inline feedback, labels, and the current head. Inline comments may need
`gh api repos/{owner}/{repo}/pulls/{number}/comments`; the conversation view alone
may omit them. Compare stable IDs to avoid reporting feedback twice.

- For new actionable feedback, evaluate it independently and make appropriate
  local fixes within scope. Run relevant checks and present the result. Publish
  only if the existing authorization covers the fixes; otherwise wait for the
  user's decision. Reply "Fixed" and resolve threads only after the fix is on the
  PR branch. Rejected findings remain open with a reason for human review.
- When authorized fixes are pushed, request another review only when needed and
  resume monitoring. Use the user's agreed commit strategy.
- Report a clean review only when Codex finished reviewing the current head with
  no findings and earlier actionable or disputed findings are resolved. A green
  check, no new comments, or repeated rejected feedback is not proof of approval.
- A progress acknowledgment or pending review is not completion. If the head
  moves, check review coverage for the new head before reporting an outcome.
- If `do-not-review` appears, stop review work. If access, a closed PR, a review
  limit, or another external condition prevents progress, report the blocker and
  preserve local work.

## Report

Provide the PR link, submission and verification result, current review outcome,
and any remaining local changes or disputed findings. Distinguish a clean review,
a pending user decision, and an incomplete or blocked review. Do not promise
background monitoring without a running or scheduled mechanism. PR submission or
review completion does not authorize merge or auto-merge.
