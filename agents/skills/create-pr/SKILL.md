---
name: create-pr
description: Submit commits as GitHub PRs using git-pile stacked diff workflow. Use when the user wants to create a PR, submit a PR, or push their work for review.
---

# Create PR with git-pile

Help the user submit commits as GitHub pull requests using the `git-pile`
stacked diff workflow.

## Context

Inspect the current branch, recent commits, staged and unstaged changes, and
GitHub PR template candidates before acting.

## Rules

- Always use `git-pile` for PR submission and updates. Do not switch to a plain
  branch-push plus `gh pr create` workflow.
- A PR must always have an associated ticket. If the ticket is not already
  explicit in the user request, surrounding context, or commit title, ask the
  user for it before proceeding.
- The PR title must exactly match the commit title.
- The PR body must be built from the repo's GitHub PR template when one exists.
- Use the commit body in the PR body. If the commit body is empty, write a short
  summary based on the commit diff.
- Add testing or QA steps when validation is needed. If no testing or QA is
  needed, explicitly say why.
- Remove sections that are not applicable. Do not leave `N/A` placeholders in
  the final PR body.

## How git-pile works

`git-pile` enables a stacked-diff workflow on GitHub. Instead of feature
branches, the user commits directly to their main branch and submits individual
commits as separate PRs using `git submitpr`.

Key commands available through Git:

- `git submitpr [commit] [--onto branch] [--base branch]` — Submit a commit as
  a new PR.
- `git updatepr <sha-or-branch> [--squash]` — Update an existing PR with new
  changes.
- `git headpr [--squash]` — Commit staged changes and update the most recent
  PR.
- `git absorb [--squash]` — Route staged changes to the appropriate previous
  commit based on files.
- `git rebasepr [commit]` — Rebase a PR branch onto the latest upstream.
- `git replacepr [commit]` — Force-replace a PR branch with current commit
  content.
- `git pilecleanupremotebranch <branch-or-sha>` — Delete remote and local
  branches for a merged PR.
- `git pilereset` — Clean up the git-pile worktree cache.

## Template workflow

1. Resolve the selected commit's subject and body.
2. Find the GitHub template.
   - Prefer `.github/pull_request_template.md`.
   - If multiple templates exist, ask the user which one to use.
   - If no template exists, build a minimal PR body with ticket, summary, and
     testing sections.
3. Render the PR body from the template.
   - Fill the ticket section with the ticket ID.
   - Use the commit body in the main description section. If the commit body is
     empty, write a concise summary from the diff.
   - Add concrete testing or QA steps, or explain why testing is not needed.
   - Remove screenshot, checklist, or other sections that do not apply.
4. Write the rendered body to a temporary file and pass it to `git submitpr`
   with `--title "$subject"` and `--body-file <file>`.

## Instructions

1. Determine what to submit.
   - Look at the recent commits and any uncommitted changes.
   - If the user specifies a commit, use that. Otherwise, default to `HEAD`.
   - If the user wants to update an existing PR, prefer `git updatepr`,
     `git headpr`, `git absorb`, or `git replacepr` instead of creating a new
     PR.
2. If there are uncommitted changes, ask the user whether to commit them first
   or submit an existing commit as-is.
3. Resolve the ticket before creating the PR.
   - Infer it from context or the commit title only when it is explicit.
   - If it is unclear, ask the user for the ticket and wait for an answer.
4. Confirm the commit to submit. Do not run `git submitpr` until the target
   commit is clear from the user request or confirmed by the user.
5. Build the PR title and body. The title must be the commit title exactly, and
   the body must follow the template workflow above.
6. Build the `git submitpr` command from the user's requested options:
   - A specific commit ref, defaulting to `HEAD`.
   - `--onto <branch>` for stacking on another PR.
   - `--base <branch>` for targeting a non-default branch.
   - `--merge-rebase`, `--merge-squash`, or `--merge` for auto-merge.
   - `--title "$subject"` and `--body-file <rendered-template-file>`.
7. Run `git submitpr` with the assembled arguments. It creates a branch from
   the commit message, cherry-picks the commit, pushes to origin, and opens the
   PR through `gh pr create`.
8. Report the PR URL, ticket, base or stack target, and any auto-merge option
   used.

## Important notes

- `git submitpr` forwards extra arguments to `gh pr create`, so `--title` and
  `--body-file` are the safest way to control the final PR content.
- Never run `git submitpr` without user confirmation of which commit to submit.
- The commit message becomes the PR title and branch name, so ensure the commit
  title is descriptive before submission.
- For stacked PRs, `--onto` sets the base branch to another PR's branch.
- If `git submitpr` fails because the branch already exists, use `git updatepr`
  instead of trying to recreate the PR.
- Verify that `gh` is authenticated before submission.
