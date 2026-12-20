# AGENTS.md — LazyKimi Project Configuration

## OVERVIEW

LazyKimi routes clear work directly. Plan unresolved decisions and use native
collaboration for independently checkable outcomes. Tracked LazyKimi runs
use the applicable evidence and completion contracts. State lives under
`.lazykimi/` and project configuration under `.kimi-code/`.

## AGENT ROLE CATALOG

| # | Role | Kimi channel | Tool surface | Model | Primary responsibility |
| --- | --- | --- | --- | --- | --- |
| 1 | `orchestrator` | Main session | `.lazykimi/` state writes only | `kimi-k3` | Workflow lifecycle: plan -> dispatch -> verify -> review -> loop; never implements |
| 2 | `planner` | `plan` | Read-only except plan artifacts | `kimi-k3` | Author ONE decision-complete family work plan per request |
| 3 | `implementer` | `coder` | Read/Edit/Write/Bash (surgical) | `kimi-k3` | Execute one bounded task: smallest correct change + DoneClaim |
| 4 | `verifier` | Main session | Read/Bash + run-scoped report Write | `kimi-k3` | Independent DoneClaim verification; confirmed/false-positive/needs-fix verdicts |
| 5 | `reviewer` | Main session | Read-only | `kimi-k3` | Multi-angle review: executability mode + gap-analysis mode |
| 6 | `security-auditor` | Main session | Read-only | `kimi-k3` | Security lane: secrets, unsafe commands, injection, permission issues |
| 7 | `qa-executor` | `coder` | Read/Bash (+evidence writes) | `kimi-k3` | Run the application; execute test scenarios; capture real-surface evidence |
| 8 | `context-indexer` | `plan` | Read-only | `kimi-k3` | Build/refresh `.lazykimi/context/`: project map, commands, structure index |
| 9 | `context-miner` | `explore` | Read-only | `kimi-k3` | Context-mining review lane: git history, docs, cross-references |
| 10 | `explorer` | `explore` | Read-only | `kimi-k3` | Codebase search; absolute paths; structured results |
| 11 | `librarian` | `explore` | Read-only; memory/docs updates | `kimi-k3` | External docs research; SHA-pinned citations; project memory |
| 12 | `gate-reviewer` | Main session | Read-only | `kimi-k3` | Final approval gate: re-audit evidence, reports, QA artifacts |
| 13 | `migration-planner` | `coder` | Read/Write/Bash (adapter docs) | `kimi-k3` | Plan LazyKimi adaptations to another host; planning only |

### Sub-Agent Channel Allocation

- **`coder` sub-agent**: implementer (bounded task execution), qa-executor (real-surface QA), migration-planner (migration plan authoring — needs coder-channel code inspection).
- **`explore` sub-agent**: explorer (codebase search), librarian (external research + memory), context-miner (context-mining review lane). All read-only for product code.
- **`plan` sub-agent**: planner (plan author), context-indexer (context index build/refresh). Read-only over the repository; plan artifacts land under `.lazykimi/`.
- **Main session**: orchestrator (root coordinator), verifier, reviewer, security-auditor, gate-reviewer (judgment roles run as main-session peers to preserve separation between orchestration and judgment).
- **Required review panel when selected**: verifier (Goal Verifier), qa-executor (QA Executor), reviewer (Code Reviewer), security-auditor (Security Auditor), context-miner (Context Miner).

## WORKFLOW PHASES

Select the route from the outcome, dependencies, risk, and approval
requirements. Read the material needed for the task. Use the planning workflow
when requested or when unsettled decisions require agreement. In an approved
plan, run ready outcomes with distinct ownership together when the host allows
it. Reconcile completed and blocked outcomes against their own evidence.
Use `lazy-collaborate` for native scheduling and targeted peer handoffs.

Review the changed output and exercise its real entry point when relevant.
Reuse current evidence while the artifact, inputs, and scope match. Escalate
verification for changed dependencies, new risk, or a required review gate.
For a durable handoff, record the current objective, accepted references,
changed decisions, and remaining work.

## EVIDENCE GATE REQUIREMENTS

The five-gate panel applies to workflows that select it. Its required gates
remain binding. The gate-reviewer consolidates the panel's verdict.

| Gate | Name | Owner | Evidence Required |
| --- | --- | --- | --- |
| 1 | **plan-reread** | orchestrator (at resume) / planner (at creation) / reviewer (at execution entry) / context-indexer (at reconstruction) | Plan file re-read end-to-end; every task has References + Acceptance Criteria + QA Scenarios + Commit instruction; all referenced paths exist |
| 2 | **automated-verification** | implementer (per-task executor) | LSP diagnostics clean on all changed files; related tests passing; full build green |
| 3 | **manual-qa** | qa-executor (or implementer) | Real-surface artifact: CLI output, HTTP response, browser screenshot, or data output — concrete, not asserted |
| 4 | **adversarial-qa** | verifier | Edge cases and regression scenarios executed with captured evidence |
| 5 | **cleanup** | implementer (lazy-remove-ai-slops skill) | No AI-slop remains; regression tests pass identically before and after; lint and type-check clean |

A failed gate blocks completion. The panel returns ITERATE (max 3 fixable issues) or REJECT (blocking). The orchestrator may not declare completion until all five gates are PASS.

## KIMI-NATIVE MODE USAGE

- Use ordinary sessions for compact work, `/plan` for design/approval, and
  `/goal <objective>` for a persistent outcome when the CLI offers these modes.
- Use `/swarm` for distinct independent outputs when the current session
  supports it. Delegate scoped work and return compact artifact references.
- Use experimental Tower when explicitly enabled and appropriate to larger,
  Git-backed coordination. Tower's survey, artifact, and build missions have
  different acceptance and merge rules. Follow the host's approvals and mode
  exclusivity. See the `lazy-collaborate` skill for the native route.

## STATE LOCATIONS

All LazyKimi runtime state lives under `.lazykimi/`. Configuration lives under `.kimi-code/`. Do not mix the two.

| Artifact | Path | Owner | Format |
| --- | --- | --- | --- |
| Boulder state (current task index, status) | `.lazykimi/state/boulder.json` | orchestrator | JSON (see `boulder.schema.json`) |
| Active loop state | `.lazykimi/state/active-loop.json` | orchestrator | JSON (see `active-loop.schema.json`) |
| Sessions ledger | `.lazykimi/state/sessions.json` | orchestrator | JSON (see `sessions.schema.json`) |
| Plan files | `.lazykimi/plans/<slug>.md` | planner (author) / reviewer (reviewer) | Markdown |
| Migration plans | `.lazykimi/plans/migration-<target>.md` | Migration Planner | Markdown |
| Evidence files | `.lazykimi/evidence/<gate>.md` | Per-gate owner | Markdown |
| Handoff summary | `.lazykimi/evidence/handoff.md` | orchestrator | Markdown |
| Schemas | `.lazykimi/schemas/*.schema.json` | LazyKimi CLI | JSON Schema |
| Project config | `.kimi-code/` (this directory) | LazyKimi CLI | Markdown + JSON |
| Agent definitions | `.kimi-code/agents/lazykimi-*.md` (or `agents/`) | LazyKimi CLI | Markdown |

The boulder state file (`.lazykimi/state/boulder.json`) is the single source of truth for "where are we in the plan?" — The context-indexer reconstructs from it, the orchestrator advances it, the verifier reads it to check plan compliance.

## State Schemas

JSON Schema (Draft 2020-12) files at `.lazykimi/schemas/` validate the runtime state files written under `.lazykimi/state/` and `.lazykimi/evidence/`. The `lazykimi init` command copies these schemas into the target project.

| Schema | Path | Validates | Required fields |
| --- | --- | --- | --- |
| `boulder.schema.json` | `.lazykimi/schemas/boulder.schema.json` | `.lazykimi/state/boulder.json` | `schema_version`, `active_work_id`, `works` (work entries: `work_id`, `active_plan`, `plan_name`, `session_ids`, `status`, `tasks_completed`, `tasks_remaining`, `started_at`, `worktree_path`) |
| `evidence.schema.json` | `.lazykimi/schemas/evidence.schema.json` | `.lazykimi/evidence/*.json` gate records | `gate`, `status`, `timestamp` |
| `sessions.schema.json` | `.lazykimi/schemas/sessions.schema.json` | `.lazykimi/state/sessions.json` | `sessions` array of records containing `timestamp`, `event`, `payload` |
| `active-loop.schema.json` | `.lazykimi/schemas/active-loop.schema.json` | `.lazykimi/state/active-loop.json` | `loop_id`, `objective`, `mode`, `started_at`, `turn_count`, `status` |

## MCP TOOLS

| Server | Tools |
| --- | --- |
| `lazykimi-run-ledger` | `create_run`, `list_runs`, `latest_run`, `read_state`, `append_event`, `update_task`, `create_checkpoint`, `recover_run`, `get_active_plan`, `generate_handoff` |
| `lazykimi-verification` | `record_evidence`, `get_evidence`, `mark_complete`, `get_completion_status` |
| `lazykimi-status-dashboard` | `get_status` |
| `lazykimi-context-graph` | `search_context`, `get_references` |
| `lazykimi-code-intel` | `get_symbols`, `find_references`, `goto_definition` |
| `lazykimi-docs` | `lookup_docs` |

## Kimi Work Limitations

Kimi Work (desktop agent, Beta 2026-06-03) is supported as a secondary host via skill import only. Limitations:

- **No plugin manifest support**: `kimi.plugin.json` is ignored. No `/plugins install` route.
- **No hooks**: The 19 hook scripts do not run on Kimi Work.
- **No `sessionStart.skill`**: No automatic skill loading on session start.
- **Manual MCP configuration**: Kimi Work does not auto-load `.kimi-code/mcp.json`. Add each of the 6 `lazykimi-*` MCP servers manually through Kimi Work's MCP configuration UI.

Setup: run `bash scripts/install-kimi-work.sh` to copy the 17 `lazy-*` skills into `~/.kimi-work/skills/`. See `docs/11-kimi-work-setup.md` for full instructions.

## CONVENTIONS

- **No emojis.** All agent output is plain text. This keeps output parseable by downstream agents and by the `lazykimi` CLI.
- **No `git add -A` or `git add .`.** Stage only the files you explicitly changed. This prevents accidentally staging secrets (`.env`, credentials) or large binaries.
- **Conventional commits.** Atomic commits in Conventional Commits format (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`). No WIP commits. Each commit must reference the plan task it implements.
- **No force push.** Never use `git push --force` or `git push --force-with-lease` unless the user explicitly requests it. Never force push to `main` or `master` — warn the user if they request it.
- **Read before modifying.** Every Edit call must be preceded by a Read of the file. Never edit blind.
- **Smallest effective change.** Make the smallest change that satisfies the request. Do not gold-plate, do not refactor surrounding code, do not add features beyond scope.
- **Stage only changed files.** When committing, list specific files. Do not use `git add -A` or `git add .`.
- **Separate commits for docs vs. code.** Documentation/memory changes (Librarian) go in their own commit, not bundled with product code.
- **Trust internal code.** Do not add error handling for scenarios that cannot happen. Do not add comments, docstrings, or type annotations to code you did not change.
- **No proactive documentation files.** Do not create `*.md` or `README` files unless explicitly requested.
- **English for agent-to-agent traffic.** Member-to-leader and member-to-peer traffic in `/swarm` is in English. When the end user addresses an agent directly, reply in the user's language.

## ANTI-PATTERNS

- Do not add hooks that block completion; use CLI/MCP gates instead.
- Do not modify MCP declarations without package lifecycle verification.
- Keep planning and implementation separate when the selected workflow requires separate owners.
- Use the independent verifier when the workflow requires independent acceptance.
- Read the source material that controls the decision.
- Do not trust subagent self-reports without independent verification.
- Satisfy every gate required by the selected workflow before claiming completion.
