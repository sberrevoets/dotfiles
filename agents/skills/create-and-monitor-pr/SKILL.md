---
name: create-and-monitor-pr
description: Create a ready-for-review GitHub pull request from the user's existing worktree, request a Codex review, and monitor the PR until review feedback arrives or Codex reports that everything looks good. Use when the user asks to create, submit, publish, or monitor a PR and wants local control over any review-driven changes before they are pushed.
---

# Create and Monitor a PR

Publish the current worktree with Git and `gh`, then monitor its review.

## Rules

- Assume the user is already working in the intended Git worktree. Do not
  create or switch worktrees.
- Require an associated ticket. Infer it only when explicit in the request,
  branch, or commit title; otherwise ask for it before pushing.
- Use the selected commit's title as the PR title.
- Keep the local branch named after the worktree. Do not rename it for PR
  submission.
- Name the remote branch `<ticket>-<body-of-work>`, where `<body-of-work>` is a
  concise lowercase kebab-case slug derived from the commit title. Remove a
  leading ticket from the title before creating the slug so it is not
  duplicated. For example, ticket `ABC-123` and commit title
  `ABC-123 Add retry handling` produce remote branch
  `ABC-123-add-retry-handling`.
- Configure the unchanged local worktree branch to track that ticket-prefixed
  remote branch.
- Create a normal, ready-for-review PR. Never pass `--draft`.
- Build the PR body from the repository's PR template and fill in its details.
  Do not leave instructional text, empty fields, or unchecked required items.
- Immediately after creating the PR, add a comment whose entire body is
  `@codex review`.
- During monitoring, never commit or push automatically. The user must be able
  to review every review-driven local change before deciding whether to commit
  or push it.

## Prepare the submission

1. Inspect the repository and worktree:
   - Confirm the current directory is inside a Git worktree.
   - Inspect `git status --short --branch`, the current branch, remotes, recent
     commits, and the diff for the commit to submit.
   - Check whether the local branch already has an upstream or open PR. Do not
     accidentally replace or duplicate an existing PR.
2. Resolve the commit to submit. Default to `HEAD` only when the user's request
   makes that intent clear.
3. If tracked or untracked changes are still uncommitted, show a concise
   summary and ask whether to commit them or submit the existing commit as-is.
   Never silently include unrelated worktree changes.
4. Resolve the ticket and base branch. Use the repository's default branch
   unless the user or repository context specifies another base.
5. Derive the required remote branch name from the ticket and commit title.
   Keep the local branch's existing worktree-oriented name. Verify that the
   remote target does not conflict with an unrelated branch or PR.
6. Push the local branch to the differently named remote branch and set it as
   the upstream only after the commit, ticket, remote branch name, and target
   base are clear:

   ```sh
   git push --set-upstream origin HEAD:<ticket-and-commit-derived-branch>
   ```

7. Verify that the local branch name is unchanged and that it tracks
   `origin/<ticket-and-commit-derived-branch>`.

## Build the PR body

1. Find template candidates in the locations GitHub supports, including:
   - `.github/pull_request_template.md`
   - `.github/PULL_REQUEST_TEMPLATE/`
   - `docs/pull_request_template.md`
   - `pull_request_template.md` at the repository root
2. Prefer `.github/pull_request_template.md`. If multiple purposeful templates
   exist and the correct choice is not evident, ask the user which one to use.
3. Copy the chosen template to a temporary file outside the repository and
   replace its prompts with concrete details from the ticket, commit message,
   diff, and validation performed.
4. Preserve the template's intended structure. Fill every applicable section
   and checklist accurately. For a genuinely inapplicable required field,
   explain why rather than leaving a placeholder. Do not claim tests passed
   unless they were run.
5. If the repository has no template, write a concise body containing the
   ticket, summary, and test or QA evidence.

## Create the PR and request review

1. Create the PR using `gh pr create` with explicit `--title`, `--body-file`,
   `--base`, and `--head` arguments. Point `--head` at the ticket-prefixed
   remote branch, not the differently named local worktree branch. Do not use
   `--draft`.
2. Capture the PR URL or number from the command output and verify the created
   PR with `gh pr view`.
3. Immediately run:

   ```sh
   gh pr comment <pr> --body '@codex review'
   ```

4. Record the review comments, reviews, and issue comments already present so
   monitoring can distinguish new feedback.

## Monitor the review

Poll approximately every 30 seconds. Continue until one of the stop conditions
below occurs; do not declare success merely because checks are pending or no
review has appeared yet.

Use `gh pr view` to inspect reviews, review decisions, comments, and checks.
Also query inline review comments because they may not appear in the normal PR
conversation view, for example:

```sh
gh api repos/{owner}/{repo}/pulls/{number}/comments
```

When helpful, use the GitHub GraphQL API to inspect unresolved review threads.
Compare stable comment or review IDs between polls and avoid reporting the same
feedback repeatedly.

Stop monitoring when:

- New code review feedback appears. Summarize it with links and distinguish
  actionable requests from informational comments. If changes are warranted,
  make them only in the existing local worktree, run relevant validation, and
  present the diff to the user. Do not commit or push those changes. Wait for
  the user to review them and explicitly decide the next action.
- Codex explicitly reports approval, no findings, or that everything looks
  good. Report that outcome and the PR URL. Do not infer approval merely from a
  successful check or the absence of comments.
- Authentication, permissions, a closed PR, or another external condition
  prevents continued monitoring. Report the exact blocker and retain all local
  work.

If Codex posts only a progress acknowledgment, continue monitoring. If other
reviewers leave code review feedback before Codex finishes, stop and surface
that feedback rather than waiting silently.

## Update after user review

Only after the user approves the local changes should you commit or push them.
Follow the user's requested commit strategy and repository instructions. After
a user-approved push, request another Codex review only when the previous
feedback was addressed and a new review is needed, then resume monitoring with
the same rules.

## Report

Provide the PR URL, ticket, local worktree branch, tracked remote branch, base
branch, PR title, validation performed, and the current Codex review outcome.
Clearly state whether any local changes remain uncommitted or unpushed.
