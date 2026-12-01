---
name: new-agentic-task
description: Start, resume, or hand off substantial work spanning sessions, multiple PRs, or delegated workers. Preserve scope, decisions, and verification in one task record.
---

# Maintain task continuity

Keep substantial work ready to resume without requiring the user to repeat
context. Use this workflow automatically when its description matches the task,
or when the user invokes it. Handle simple questions and small edits directly;
uncommitted changes alone do not require this workflow.

## Establish the current task

Infer the goal, authorized stage, scope, and completion condition from the user's
request and existing context. State material assumptions briefly and continue
within that scope. Do not require a form, a new plan, or routine approval.

Find an existing task record from the current conversation, plan, or named task
folder before creating one. Reuse it when it describes the same work. Follow
repository conventions for artifacts; otherwise use
`.artifacts/<task-slug>/task-state.md`. Keep the record local and out of commits.
For a read-only task, create local bookkeeping only if permitted; otherwise keep
state in the conversation and provide a compact handoff when needed.

Maintain these facts in a compact record, omitting fields that do not apply:

- Goal, current authorized stage, scope, and completion condition.
- Decisions, their reasons, and authorization from the user; distinguish
  confirmed choices from assumptions and link to the source when available.
- Current work and next action, including dependencies between PRs or steps.
- Relevant plan, workspace or branch, ticket, PR, and worker session links/IDs.
- Verification evidence: what was checked, the revision or run it applies to,
  the result, and any remaining uncertainty. Link to logs instead of copying them.
- Blockers and the specific input or external change needed to resolve them.

Use an existing plan for design and sequencing; link it instead of copying it.
Keep its milestone status consistent with the record. Update state after material
changes and before a handoff or completion, rather than logging each tool call.
Do not store credentials or tokens.

## Continue or resume

Read the record before resuming, then check the relevant live workspace, PR,
checks, or remote session. Treat saved status as a lead to verify, not proof that
work is current or complete. Preserve existing work and authorization; resolve
conflicting or stale facts before acting on them.

Use the workspace and tools already suitable for the task. This skill does not
require the `agents` CLI, create or switch branches, launch workers, or start
external jobs by itself. Follow the user's chosen tools and repository rules.

When delegation is authorized, pass the worker the goal, scope, completion
condition, allowed actions, and required evidence. Save the returned session ID
and link promptly. After a connection error, check for an existing remote job
before retrying creation. Resume that job when it exists. Give each worker its
own status section or file; have one coordinator maintain shared task state.
Verify the worker's actual output and relevant checks before accepting completion.

For status requests, check current facts and report progress, blocker, and next
action briefly. Continue the active task within scope; a status request does not
cancel it or authorize a new stage. Do not promise background monitoring unless
an actual running process or scheduled mechanism provides it.

## Finish the authorized stage

Compare the result with the recorded completion condition. Verify the relevant
behavior or deliverable and fix failures caused by the work within scope. A
worker's completion message, passing checks alone, or a written plan does not
establish that the user's goal is met.

Record the final evidence and report the result, links, and material limits.
Mark the stage complete only when its conditions are met. If blocked, preserve
completed work and name the unresolved blocker and next action. Do not advance
to another stage, publish, merge, or schedule work without authorization.
