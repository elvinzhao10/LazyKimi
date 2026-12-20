# LazyKimi Plugin Changelog

## [2.0.1] — Patch release

- Repair marketplace contract digests, release inventory ordering and the cross-host naming guard.

## [2.0.0] — Release candidate

- Visual project workspace for engineering, research and operations.
- Adaptive native collaboration with structured, editable visualizations.
- Updated setup, onboarding and release documentation.

## [1.4.2] — Release candidate

- Refined visual Canvas with editable metrics and multi-series trends.
- Adaptive native collaboration and scoped verification; bounded worker observations.
- Local release candidates pending publication.

## [1.4.1] — 2026-11-01

Prepare the combined verification/history/scale release, native adapter guidance and consistent runtime/MCP identities. See the root release notes and 1.4.1 integration guide. Model-driven host acceptance remains deferred.

### Verification, history and scale

Release **1.4.1** combines the former 1.4.1 and 1.4.2 verification, history and scale scope. Live-host acceptance is **deferred by the maintainer as of 2026-10-30**, and remains pending.

- Retain versioned verification scenarios, compare attempts by their source/criterion/plan subject, and promote an observed failure into an unverified regression scenario.
- Bind rerun review to the exact plan, criterion and captured source. Pending, rejected, stale and used approvals cannot authorize another native attempt; independent verification remains required.
- Inspect checkpoint/decision history through authenticated, paginated reads. Deduplicate identical runtime events with transactional recovery while retaining the original ledger and failed attempts.
- Preserve first-review plan bytes, correct legacy review-state updates, and harden owned-process cleanup against PID reuse and exit races.
- Reduce repeated replay and unnecessary review-source capture in measured local cases. These measurements do not establish whole-task latency, token or cost savings.

Kimi Code CLI, Code Desktop, VS Code/ACP and Kimi Work are distinct surfaces. Native Plan mode requires user review; package review cannot bypass it. MCP project binding remains explicit. Partial skill discovery/MCP handshake is not complete host acceptance.

See the [1.4.1 completion record](docs/verification/1.4.1-completion.md).

## Platform audit (2026-10-27)

Document CLI 2.3.0 qualified plugin skill and command names, route-specific host acceptance, the hook cwd documentation conflict, and current dashboard features. Local MCP integration verifies six servers and 35 tools; no live current-client acceptance or new efficiency claim. See the [platform audit](docs/reference/platform-status-2026-10-27.md).

## [1.4.0] - Local dashboard core and honest capability labels

- Vendor the family's portable dashboard core hash-pinned (`shared/dashboard/` + `dashboard.vendor.json`) and ship the Kimi-native `shared/dashboard-host/` adapter: browser entry, loopback-bound local service (port-0 default, credentials at mode 0600), transactional edits, queue planning, and producer-context copy.
- Grow `lazykimi-status-dashboard` from 4 to 6 tools (`dashboard_service` plus the read-only `copy_task_context`); the declared surface is 6 servers / 34 tools, extended to 35 by the project platform tool.
- Record honest capability labels: browser, transactional edits, project queue, context copy, and observations available; embedding, chat handoff, and wake unobserved; native host readiness pending. Queue edits never start work; activation is a separate explicit action, and project-bound MCP binding rules are unchanged.
- Add the hash-pinned vendored-tree exemption to the product-naming guard: vendored bytes stay exempt only while they match `dashboard.vendor.json` pins, so edits resurface review.
- Correct the stale tool-count mirrors (status-dashboard 4 to 6, family total 32 to 34) across the README and docs, neutralize a committed machine-local path in the history docs, and document the project-scoped doctor init gate (`load-check` validates bare extractions).
- Port the persistent project platform through the Kimi native adapter: vendor the family's `shared/project/` tree hash-pinned (`project.vendor.json`), add `scripts/state/project-dashboard-bridge.py` over the `.lazykimi/project/` store and the `.lazyseries/project.json` registry, ship `shared/dashboard-host/project.mjs` (init/read/command, observe from Kimi journal/CAS producer evidence, typed tool surface with pre-init inertness), add the typed `project` tool to the status-dashboard server (6 servers / 35 tools), and record the per-surface capability table in the product-surfaces guide. Package proof only; no host adoption claimed.
- T8 host-harness capability rescan (2026-10-18): adopt the stable native Kimi Code CLI hook events `TurnStarted`, `UserPromptQueued`, and `TaskStarted` (shipped upstream in CLI 0.32.0, 2026-08-04) as advisory manifest-only ledger hooks — 16 to 19 inline hook events; `SessionHeartbeat` is documented but deliberately not adopted (60-second firing cadence, no gating consumer). Record the per-surface rescan table (CLI 2.2.0, Desktop 1.1.0 Linux/Remote Control, plugin-manager `mcp enable|disable` and `reload`, `kimi app` as the documented chat-handoff seam) with observation dates and URLs; native host readiness and chat handoff stay pending.

## [1.3.5] - Runtime verification and platform clarity

- Execute real runtime-floor exercises and check optional LSP requirements separately.
- Bound hook input and avoid payload-sized process arguments while preserving host contracts.
- Refresh platform identities and native feature guidance; begin shared verification code.
- Carry reviewed dependency patches in a new versioned release.

## [1.3.4] — 2026-09-30

- Serialize task claims and iteration limits; preserve blocked and exhausted outcomes without completion authority.
- Preserve run history, reject stale snapshot commits, and require every intended task done before finalization.
- Isolate malformed verification requests and return MCP content blocks; record advisory hooks through the transaction authority.
- Repair native adapter and package lifecycle boundaries; retain explicit pending host acceptance. See the root release notes.

> **Historical/non-operational record.** This dated change history is retained
> for context only. In a repository checkout, current guidance is in
> `README.md`, `AGENTS.md`, and `lazykimi-plugin/README.md`; a copied package
> should use its local `README.md`.

## v1.3.3 — Full family parity port with LazyZCode v1.3.3 (2026-09-29)

- **Family alignment jump 0.x → 1.3.3.** LazyKimi adopts the LazySeries
  family version so shared contracts can be pinned byte-identically against
  LazyZCode v1.3.3 (released 2026-09-29). The version number now denotes
  family contract parity, not elapsed local development time; the previous
  0.2.0/0.3.0 drift is reconciled below and in the v0.3.0 entry.
- **Agents:** replaced the 11 Greek-myth agents
  (`lazykimi-{sisyphus,metis,hephaestus,oracle,momus,prometheus,atlas,
  cleaner,explorer,librarian,migration-planner}`) with the 13 family role
  agents (`lazykimi-{orchestrator,planner,implementer,verifier,reviewer,
  security-auditor,qa-executor,context-indexer,context-miner,explorer,
  librarian,gate-reviewer,migration-planner}`) carrying lazyzcode v1.3.3
  semantics on Kimi's coder/explore/plan/main dispatch channels, plus the
  `validate-agent-frontmatter.js` gate.
- **Commands:** grew 9 → 20 to the family canonical set (added
  lazy-librarian, lazy-migration-planner, lazy-new-run, lazy-offboard,
  lazy-onboard, lazy-resume, lazy-reviewer, lazy-status, lazy-ultrawork,
  lazy-update, lazy-verifier, lazy-verify; retired the
  lazy-remove-ai-slops command — it remains available as a skill).
- **Skills:** grew 17 → 19 (renamed lazy-lcx-report-bug → lazy-report-bug;
  added lazy-review-work and lazy-ultrawork) and ported the v1.3.3 skill
  semantics (plan format with `## Final Verification Wave`, dispatch
  records, DoneClaim protocol, goal tiers, selection-only adaptive layer).
- **Contracts:** copied the family-shared byte-identical contract base from
  lazyzcode v1.3.3 (shared semantics, adaptive harness, automatic tooling,
  capability readiness v1/v2, evaluator pair, canonical schemas, fixtures)
  with `cp`; the pre-existing local `automatic-tooling-contract.v1.json`
  had drifted from the family copy and was replaced by the LazyZCode
  version (family contract wins over local edits); added the Kimi
  per-host contracts (marketplace route contract
  with the three Kimi routes, hook consumers for the 16 events, lifecycle
  schemas, marketplace receipt schema) and the
  `lazykimi-regenerate-marketplace-contract.js` inventory script.
- **Package support:** ported `rules/`, `templates/`, `schemas/`, and
  `assets/` (+ truthful asset source manifest) to the family shape.
- Later waves (hooks hardening, 6-server/32-tool MCP surface, `.lazykimi/`
  run-state + loop scripts, tooling layer, lifecycle machinery, verify
  suites, docs, CI, host verification) land on this branch and are
  documented in their own sections as they ship.
- **T21 host verification pass (2026-09-30):** probed the real Kimi Code CLI
  v0.27.0 on this machine. Confirmed on-host: the `[[hooks]]` TOML schema
  (critical-8 appended by `install-hooks.sh` validated by `kimi doctor
  config`; full uninstall removes exactly those blocks), the `Write`/`Edit`
  PreToolUse tool names (real `tools.set_active_tools` transcript), and the
  Kimi Work skills-import target (`~/.kimi-work/skills`, 19-skill installer
  run + snapshot restore). Adapted the agent effort scale to the observed
  `kimi-k3` surface (`support_efforts = ["low","high","max"]`): `standard`
  → `high` and `xhigh` → `max` across the six affected agents, the
  frontmatter validator, the policy test, and `docs/reference/model-routing.md`.
  Live-session claims (auth-gated: expired OAuth credential) remain
  documented-untested; HOST READINESS stays PENDING. Full outcome table in
  `lazykimi-evaluation.md` ("T21 host verification pass").

## v0.3.0 (unreleased)

> Reconciled from git history 2026-07-20; manifests were never bumped —
> shipped manifests remained 0.2.0. The three commits below were verified
> through the v0.3.0 capability hardening plan; the version string "0.3.0"
> never shipped in `kimi.plugin.json`/`package.json`.

- `64a0501` (feat): capability hardening — `.kimi-code/rules/lazykimi.md`
  project rules; `sync`, `handoff`, `completion-status` CLI commands;
  optional-MCP enable/disable lifecycle; dynamic rule matching in
  post-tool-use; post-compact recovery in pre-compact/session-start; v003
  regression expansion (SSRF, path traversal, hooks, evidence gates);
  `.lazykimi/logs/` seeding; doctor required-vs-optional MCP validation;
  verify evidence-gate skip for fresh targets; sync preserving
  user-managed blocks.
- `5ab1987` (docs): added the v0.3.0 capability hardening plan.
- `69450fd` (docs): added v0.3.0 verification evidence and review report.

## v0.2.0 — Spec compliance + Kimi Work support (2026-07-18)

- Moved plugin manifest from `.kimi-code/plugin.json` to `kimi.plugin.json`
  at plugin root per Kimi Code CLI spec; inlined 16 hooks with `./hooks/...`
  commands; inlined 6 `mcpServers` with `./mcp/.../server.py` commands.
- Removed `${KIMI_PLUGIN_ROOT}` interpolation from `.kimi-code/mcp.json`
  (Kimi does not interpolate env vars in mcp.json); `lazykimi init` now
  rewrites the `__KIMI_PLUGIN_ROOT__` placeholder to an absolute path.
- Deleted `hooks/hooks-config.toml` (superseded by inline manifest hooks).
- Added `get_active_plan` and `generate_handoff` tools to `run-ledger` (10
  tools; 21 total across all MCP servers).
- Added 8 advisory hook scripts for full 16-event Kimi coverage
  (PostToolUseFailure, SessionEnd, SubagentStart, StopFailure, Interrupt,
  PermissionRequest, PermissionResult, Notification).
- Created 4 JSON Schema files at `.lazykimi/schemas/` (boulder, evidence,
  sessions, active-loop) using Draft 2020-12.
- Added v2 `marketplace.json` at plugin root for `/plugins marketplace`.
- Fixed `commands` manifest field to point to `./commands/` (the actual
  location of the 9 `.md` slash command files).
- Aligned npm `package.json` `name` to `lazykimi` and `version` to `0.2.0`
  to match the manifest and the `bin` mapping.
- Added Kimi Work setup script (`scripts/install-kimi-work.sh`) and
  `docs/11-kimi-work-setup.md` documenting Kimi Work as a secondary host
  (skills import only — no plugin manifest, hooks, or sessionStart).
- Fixed `code-intel/server.py` file handle leak (`with open(...)`).
- Added 3 v002 regression tests (manifest, mcp paths, inline hooks);
  updated v001 tests for 16-hook expectation; refreshed integration test.

## v0.1.0 — Initial Kimi-native port (2026-07-17)

- Ported the evidence-led agent workflow harness from LazyBuddy (CodeBuddy
  host) and LazyTrae (Trae host) to Kimi Code CLI as the primary host, with
  Kimi Work as the secondary host.
- Packaged 17 `lazy-` skills under `.kimi-code/skills/`, adapted from the
  LazyTrae skill set with Kimi-native `whenToUse` triggers and
  `/skill:<name>` / `/<name>` invocation conventions.
- Defined 11 Greek-myth agent roles under `agents/` and mapped them to
  Kimi Code CLI's three built-in sub-agent channels (`coder`, `explore`,
  `plan`) plus the top-level main agent, preserving the
  planner/implementer/verifier separation the five evidence gates depend on.
- Implemented 8 hook scripts under `hooks/` covering SessionStart,
  UserPromptSubmit, PreToolUse (Bash), PostToolUse, Stop, SubagentStop,
  PreCompact, and PostCompact, with a TOML registration fragment for
  `~/.kimi-code/config.toml` and an idempotent `install-hooks.sh` installer.
- Implemented 6 local MCP servers under `mcp/` (run-ledger, verification,
  status-dashboard, context-graph, code-intel, docs) exposing 21 tools over
  stdio JSON-RPC, with SSRF and path-boundary protections inherited from
  LazyBuddy.
- Built the `lazykimi` TypeScript CLI under `src/` providing `init`,
  `doctor`, `load-check`, `verify`, `mcp`, and `uninstall` commands,
  compiling to `dist/index.js`.
- Documented the five evidence gates (plan-reread, automated-verification,
  manual-qa, adversarial-qa, cleanup) and the seven workflow phases
  (Explore, Plan, Implement, Verify, Review, Librarian, Handoff).
- Mapped the workflow onto Kimi-native modes: `/swarm <task>` for parallel
  Explore and independent task execution, `/goal <objective>` for durable
  autonomous objectives, and `/plan on|off` for the Plan phase.
- Established `.lazykimi/` as the runtime state root (boulder, sessions,
  plans, evidence, schemas) and `.kimi-code/` as the project configuration
  root, keeping the two strictly separated.
- Added the learner documentation tree under `lazykimi-plugin/docs/`
  (10 pages) and the public capability comparison at
  `lazykimi-evaluation.md`.
- Verification scope: macOS only. Package readiness is package evidence,
  not proof of live Kimi Code CLI or Kimi Work host loading.

---

_Versioning follows semantic versioning from v1.0.0 onward. Historical v0.x
entries remain as the pre-stable development record._
