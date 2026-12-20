# LazyKimi 1.4.1 native integration

Release 1.4.1: 2026-11-01. The maintainer authorized final audit and publication; published tags and release assets are the distribution authority.

Kimi Code CLI uses kimi.plugin.json and the native plugin manager. Code Desktop, VS Code/ACP and Kimi Work are distinct surfaces. Project MCP is registered in the trusted workspace’s `.kimi-code/mcp.json`. Native Plan approval stays host-owned.

## Native versus portable behavior

The app owns plugin discovery, native tools, user settings, model/provider selection, permissions and live sessions. This package contributes the appropriate manifests/project assets and bridges. The shared local dashboard, verification and run ledger remain package capabilities; a working browser fallback is not native embedding. Do not start a parallel loop/scheduler or copy host settings into package state. Simple requests stay direct.

## Current host versions

Kimi Code CLI 2.10.0 and Code Desktop 1.7.0 were published December 10.
The December 15 native downloads returned Code CLI 2.10.1 and signed Code
Desktop 1.7.1, ahead of the public changelogs.
Both release notes describe experimental Tower batch scheduling and fixes
for abandoned MCP and child processes on exit. Verify cleanup in the
actual host before using those fixes as lifecycle evidence.
[CLI changelog](https://www.kimi.com/code/docs/en/kimi-code-cli/changelog.html) ·
[Desktop changelog](https://www.kimi.com/code/docs/en/kimi-code-desktop/changelog.html)

Use a native AgentSwarm batch when the next phase needs all of its
results. Use background Agents and WaitFor when one accepted result can
release downstream work while the other tasks continue. In the 2.10.1
loopback fixture, background dispatch started the dependent scope before
independent research completed. The batch used six model requests and the
background route used ten. Choose based on the dependency rather than
turning on extra coordination for every run.

For parallel work with a shared prompt, enable Kimi Code Swarm explicitly
and give the lead independent items. CLI 2.10.0 accepted eight items in
manual permission mode with a native concurrency cap of two. It refilled
one slot while the first worker remained active, then resumed that
worker alone after a synthetic revision. Use the returned worker ID and
the revised prompt in `resume_agent_ids`. Resume keeps that worker's
existing context. One call can also carry new `items` and
`resume_agent_ids` together. CLI 2.10.0 verified that a resumed worker
retains its earlier group context while a new ready scope gets its own
worker. Unaffected workers did not run again. The probes used local
fixture responses. Live Desktop Swarm remains an acceptance check.
[AgentSwarm tools](https://www.kimi.com/code/docs/en/kimi-code-cli/reference/tools.html) ·
[Concurrency setting](https://www.kimi.com/code/docs/en/kimi-code-cli/configuration/env-vars.html)

The native scheduler ramps fanout after its initial launches. Consolidate
tiny related checks into fewer worker scopes and keep each input identifiable
in the results. On revision, send only affected inputs back to their owner.
If the scopes must stay
separate, small Swarm calls can finish shorter work sooner at the cost of
extra lead turns. A local fixture with 24 short scopes at a cap of four
observed that tradeoff. Longer or dependency-bound work can benefit from
native refill within one call. Use the host's limits and keep ready
dependents separate from the work that unlocks them.

When a slow independent scope would hold a short prerequisite in a
foreground Swarm, start the slow scope in a background `Agent` and put
the short prerequisite in a foreground `Agent` in the same tool batch.
Kimi Code CLI 2.10.0 returned the prerequisite directly while independent
research continued. The print-mode fixture used eight local model calls,
compared with ten when both initial scopes ran in the background. Both
routes released the dependent early. With a background receipt or an
opt-in `WaitFor` receipt, read `TaskOutput` once if the result is missing.
In `kimi -p`, the default `print_background_mode = "steer"` starts a
turn when a background task finishes. Use the host's timeout and turn
limits for a bounded scripted run.
[Background task tools](https://www.kimi.com/code/docs/en/kimi-code-cli/reference/tools.html#background-tasks)

For a user-enabled Tower session, the collaboration skill batches
independent, ready work through native missions. Select **survey** for
read-only research, **artifact** for files such as reports and analyses,
and **build** for code changes. Surveys close with zero diff. Artifact
merges use the user's acceptance of the exact committed tip. Build merges
use Tower's independent review. Wait for upstream artifacts before
dispatching their consumers because merge dependencies govern integration.
Reuse native completion events and review results for the acceptance
checks they cover. For ordinary tasks outside Tower, use Agent and the
workspace's existing artifact storage.
[Tower guide](https://www.kimi.com/code/docs/en/kimi-code-cli/guides/tower.html)

The earlier CLI 2.9.1 and Code Desktop 1.6.1 were published December 7.
CLI 2.9 loads MCP tools on demand. Check one actual operation when needed
after the project is bound. If its tool arrives after initial discovery,
select it with `select_tools` on a dynamic-tool model, or start a new session
on a model that freezes the initial tool list. Start project memory setup
only when needed with `/skill:lazykimi:lazy-init-deep`.
[CLI releases](https://www.kimi.com/code/docs/en/kimi-code-cli/changelog.html) ·
[Desktop releases](https://www.kimi.com/code/docs/en/kimi-code-desktop/changelog.html) ·
[MCP discovery](https://www.kimi.com/code/docs/en/kimi-code-cli/customization/mcp.html#loading-tools-on-demand)

The checksum-verified CLI 2.9.1 installed LazyKimi 1.4.1 from a local path
after an explicit trust confirmation in a temporary profile. The native
plugin manager showed the earlier installed package and its six manifest MCP declarations. The current package registers these servers through the workspace route.
The profile had no model configured. Skill execution and project-bound
MCP tool calls remain separate live checks.
[Native plugin manager](https://www.kimi.com/code/docs/en/kimi-code-cli/customization/plugins.html)

Kimi Work runs inside the separate Kimi desktop client. On December 12,
the official macOS download redirected to 3.2.33, matching the Work
changelog. This release adds DOCX editing in the preview panel and
restores switching from an HTML preview to its source. The installed
Kimi app on this Mac reports 3.2.3.
[Work release notes](https://www.kimi.com/en/help/kimi-work/release-notes) ·
[Kimi macOS download](https://appsupport.moonshot.cn/api/app/pkg/latest/macos/download)

## Open the dashboard in the browser

For a local Code Desktop project, export the single dashboard connector
with `lazykimi mcp --dashboard-only --project-root "/absolute/path/to/project"`.
Merge the exported server entry into that project's `.kimi-code/mcp.json`,
preserving existing entries. Create a new trusted session in that project
after saving. Desktop reads the project MCP configuration when the session
starts. For SSH projects, configure MCP on the remote host and use a
browser on the dashboard machine to reach its loopback URL.
[Desktop MCP settings](https://www.kimi.com/code/docs/en/kimi-code-desktop/settings-and-extensions.html#mcp) ·
[Desktop project guide](https://www.kimi.com/code/docs/en/kimi-code-desktop/project-and-session-management.html)

Use `--eager-dashboard` with that export when the next session needs the
dashboard immediately. It makes that one tool available inline at session
start. The ordinary export follows Kimi's native loading settings, which
can defer its declaration until needed. Start a new session after
changing the exported configuration.
[MCP tool loading](https://www.kimi.com/code/docs/en/kimi-code-cli/customization/mcp.html#loading-tools-on-demand)

Call the status-dashboard MCP tool `dashboard_service` with `action: open`
and the project ID. Omit `run_id` to open an initialized project, or supply
an existing run ID for its run views. The response includes browser guidance
for Code Desktop and CLI; the service call itself does not open a browser.

In Kimi Code Desktop, when the user asks to open the page and the main
Agent has available, permitted built-in browser control, use that control
to open the returned URL. Leave access-key entry to the user and keep
browser permission settings unchanged. If that control is unavailable or not permitted,
select **New tab → Browser** in the right panel or **File → New Browser Tab**,
then enter the returned URL. Manual navigation uses the session's browser
tab. On Code Desktop 1.6.1 and 1.7.0, the
browser opened the authenticated local dashboard and restored the selected
plan on reload while the Kimi account was signed out. Signed-in project
MCP discovery remains open.
Background subagents need the separate
**Allow subagents to control the browser** setting, which defaults to off.
For Kimi Code CLI or an ACP editor without a browser panel, use the
system browser on the machine running the service. Kimi Work's Plugin
Builder browser is a separate surface. Its local dashboard access and
reload behavior remain unverified.
[Kimi Code Desktop browser](https://www.kimi.com/code/docs/en/kimi-code-desktop/built-in-browser.html) ·
[Kimi Work personal plugins](https://www.kimi.com/en/help/plugins-and-skills/create)

Kimi Work also documents HTML artifact previews and chat widgets that
can be saved to a native Dashboard. A signed-in Work session is still
needed to establish whether its built-in browser can open and restore
the live LazyKimi service. [Work release notes](https://www.kimi.com/en/help/kimi-work/release-notes) ·
[Work widgets](https://www.kimi.com/en/help/kimi-work/widgets)

Use the complete loopback URL returned by the service. Read the protected
access key locally and paste it into the dashboard's Connect form. Keep the
key out of URL parameters, conversation transcripts, and screenshots. If the
host browser cannot reach that loopback address, use the system browser on
the machine running the service.

## Acceptance and release gates

- Package: version classification, load/contract checks, relevant adapter regressions and extracted-archive validation.
- Host: record exact client/build/route, verify one command/Skill, roles/hooks as applicable and six project-bound MCP connections. These model-driven tests remain deferred; absent evidence stays pending.
- Release: green CI at the exact PR head, matching 1.4.1 runtime/manifests, self-contained archives and recorded digests. After maintainer authorization, merge the verified head, tag the merged revision, run the gated release workflow and verify the published asset. Keep auto-merge disabled and do not bypass failed gates.

See [platform audit](platform-status-2026-10-30.md) for first-party documentation, build distinctions and known limits; [Kimi surface matrix](kimi-product-surfaces.md) for route-specific contracts; and [release notes](../../RELEASE_NOTES.md) for the complete combined scope. Historical dated records retain their original version and observations.
