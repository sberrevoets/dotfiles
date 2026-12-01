- Never include your own credentials (Claude, Anthropic, OpenAI etc.) in git
  commit messages
- Keep commit titles and messages short and to the point
- Include important details that may be relevant context for AI agents or humans
  in git commits

## Task execution

- Infer the goal, scope, constraints, and completion condition from the request
  and existing context. Do not require the user to supply a task template.
- For substantial work, briefly state the intended result and any material
  assumption. Continue without routine confirmation. Ask only when missing
  information would materially change the result or authorization is required.
- Questions and requests to investigate or plan authorize that stage. Requests
  to implement authorize implementation and relevant verification. Preserve
  existing approval boundaries and any authorization already given.
- Choose the smallest complete solution using existing mechanisms. Add
  abstractions, options, dependencies, or fallback paths only when a current
  requirement needs them. Preserve safeguards needed for correctness.
- Keep unrelated improvements out of scope. If the requested approach does not
  serve the goal, explain the issue before expanding or changing the work.
- Before an experiment, define the baseline, change under test, measurement,
  and main sources of uncertainty. Separate observed results from estimates.
- Continue through verification and fixes within the authorized scope. Stop at
  the agreed completion condition or a real blocker. Do not silently expand a
  completed stage into implementation, publishing, or another stage.
- Before reporting completion, compare the result with the original goal.
  State what was verified and identify any remaining work or unverified claims.
- Treat status questions as requests for updates. Continue the active task
  unless the user asks to stop or changes the objective.
- For work spanning sessions, multiple PRs, or delegated workers, use the
  `new-agentic-task` skill to preserve task state when that skill is available.
  Handle small tasks directly without extra records or workflow steps.
