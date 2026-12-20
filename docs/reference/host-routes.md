# Host routes reference

## 2.0.0 installation and upgrade checklist

1. Select the supported route for your installed Kimi Code client. Use official host documentation for account configuration.
2. Select an explicitly supplied checksummed local candidate, or an immutable published release. Keep the previous package and its receipt for recovery.
3. Follow the durable lifecycle and native plugin or connector instructions below for the selected host. Keep existing user configuration and project records.
4. Start a fresh native session. Confirm the expected plugin or MCP connector is available. Open a disposable plan in the host browser using the returned local dashboard URL and access key.
5. Confirm project identity and one real workflow. Package readiness, live connector discovery, hosted execution and native browser rendering are separate observations.



Status: v1.4.0 (T8 rescan 2026-10-18). LazyKimi reaches its hosts through
three routes. The authoritative machine-readable definition is
`contracts/marketplace-route-contract.v1.json` (inventory: 20 skills, 20
commands, 13 agents, 19 adopted hook events, 6 MCP servers, 36 MCP tools);
this page explains each route and the manual connector spec for Kimi Work.

## Route 1 — `kimi-plugin-manifest` (default full route)

- **Registration**: `/plugins marketplace <absolute-path-to-marketplace.json>` using `lazykimi-plugin/marketplace.json`
  (v2 shape), then install the `lazykimi` plugin.
- **Delivers**: skills, commands, agents, and 19 inline hook events
  (`./hooks/<script>.sh`).
- **Project memory**: run `/skill:lazykimi:lazy-init-deep` when you need to create
  or refresh it. The Skill loads on request.
- **Project MCP**: from an installed LazyKimi CLI, run
  `lazykimi mcp --json --project-root /absolute/path/to/project`.
  Merge the generated entries into that project's `.kimi-code/mcp.json`.
  The server launchers need Bash, Node, and Python 3.11+ on the host's PATH.
  Trust that workspace in Kimi, then start a new session and check `/mcp`.
  The native manifest already supplies hooks. Skip the separate hook installer.
  [Kimi plugin manifest](https://www.kimi.com/code/docs/en/kimi-code-cli/customization/plugins.html#mcp-servers-in-plugins) ·
  [Project MCP and trust](https://www.kimi.com/code/docs/en/kimi-code-cli/customization/mcp.html#workspace-trust)
- **Evidence**: observe command, agent, and hook loading in the host. Verify
  project MCP connections in the selected workspace.

## Route 2 — `project-init-route` (manual project route)

- **Registration**: `lazykimi init` (optionally `--mcp-mode <mode>`, default
  `orchestrated`) copies `.kimi-code/`, `.lazykimi/`, and `mcp.json` into the
  project, then `bash lazykimi-plugin/scripts/install-hooks.sh --project-root
  <path>` appends the **critical 8** `[[hooks]]` entries to
  `KIMI_CODE_HOME/config.toml` when set, otherwise `~/.kimi-code/config.toml`
  (see [hook-policy.md](hook-policy.md) for the
  split). SessionStart, prompt continuation, and Stop use the package path
  recorded by the installer. After updating, run `lazykimi sync` and rerun
  the hook installer to refresh existing entries.
- **Placeholder rewrite**: the shipped `.kimi-code/mcp.json` template uses the
  `__KIMI_PLUGIN_ROOT__` placeholder because Kimi does NOT interpolate
  environment variables in `mcp.json`. `lazykimi init` rewrites the
  placeholders to absolute plugin and project paths and explicit
  `--project`/`--mode` adapter arguments. Re-run
  `lazykimi init --mcp-mode <new>` to change modes; the rewrite is idempotent.
- **Mode persistence**: the selected mode is recorded in
  `.lazykimi/config.json` (`"mcpMode"`); `lazykimi doctor` and load-check
  report it.
- **Boundary**: the remaining 11 advisory hook events activate only through
  route 1; this route installs exactly the critical 8.

## Route 3 — `kimi-work-skills-fallback` (recovery/secondary)

- **Registration**: `scripts/install-kimi-work.sh` — skills import only via
  Kimi Work's Skills UI (19 `lazy-*` skills). Commands, agents, and hooks are
  not delivered by this fallback. Kimi Work supports full plugins; LazyKimi
  full-plugin loading remains experimental until live proof.
- **MCP**: manual connector configuration (spec below).
- **Boundary**: package evidence proves the source skills are present and
  importable, not that Kimi Work loaded them. See
  [11 — Kimi Work setup](../11-kimi-work-setup.md).

## Manual MCP connector spec (Kimi Work and any MCP-configurable host)

Add the six servers one at a time through the host's MCP configuration UI,
observing each connection before adding the next. Each entry is a stdio
launcher; run from a checkout, `<root>` is the absolute path to the
`lazykimi-plugin/` directory:

| Server | Launcher | Purpose |
| --- | --- | --- |
| `lazykimi-run-ledger` | `node <root>/scripts/kimi-project-mcp.js run-ledger --project <project>` | Durable run records (9 tools) |
| `lazykimi-verification` | `node <root>/scripts/kimi-project-mcp.js verification --project <project>` | Verification store and gates (7 tools) |
| `lazykimi-status-dashboard` | `node <root>/scripts/kimi-project-mcp.js status-dashboard --project <project>` | Run status views, local dashboard service, producer-context copy, project and visualize (8 tools) |
| `lazykimi-context-graph` | `node <root>/scripts/kimi-project-mcp.js context-graph --project <project>` | Local relationship queries (5 tools) |
| `lazykimi-code-intel` | `node <root>/scripts/kimi-project-mcp.js code-intel --project <project>` | Diagnostics/navigation helpers (5 tools) |
| `lazykimi-docs` | `node <root>/scripts/kimi-project-mcp.js docs --project <project>` | Fixed-registry docs lookup (2 tools) |

Rules that travel with the spec:

- Use absolute paths resolved at configuration time. Never paste
  environment-variable interpolation into an `mcp.json` —
  Kimi does not expand it; that is why the package ships the
  `__KIMI_PLUGIN_ROOT__` placeholder and rewrites it in `lazykimi init`.
- The adapter requires an absolute project binding and validates it before
  launching a server. Project configuration supplies that binding.
- A connected server is a host observation: one at a time, confirmed in the
  host UI, before the next is added.

## Honesty rules

- No route's installation proves host readiness. `HOST READINESS` stays
  `pending` until a complete observation receipt exists (one loaded skill,
  command, agent, hook, and all six MCP connections, bound to the active
  source/version/build/session).
- Route capabilities described here are `documented-untested` until that
  receipt lands; see the evaluation document for the current evidence scopes
  (`package`, `probe`, `current-session`).

## Current client and removal boundary

See [the dated platform audit](platform-status-2026-10-27.md) for current CLI, VS Code, ACP, Code Desktop and Work distinctions. Direct installation uses `/plugins install <path-or-url>`; pin a release/commit URL when required. `/plugins remove <id>` removes the installation record, retaining the managed copy and original source; package removal must not guess or delete host-managed caches. Plugins are user-scoped. Reload or start a new session before observing the result. The 2026-10-18 rescan additionally documented `/plugins enable|disable <id>`, `/plugins mcp enable|disable <id> <server>` (per-server MCP toggling for an installed plugin), `/plugins reload` (re-reads `installed.json` and manifests without a session restart), and the `KIMI_CODE_PLUGIN_MARKETPLACE_URL` custom-catalog variable ([plugins reference](https://www.kimi.com/code/docs/en/kimi-code-cli/customization/plugins.html)); none of these change the routes above, but a user can now disable individual plugin MCP servers host-side, which route observations must record.
