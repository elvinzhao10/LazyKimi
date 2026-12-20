# Kimi Work setup

Kimi Work supports the full plugin definition: skills, MCP, agents, hooks,
commands, and system instructions. See the [official plugin overview](https://www.kimi.com/en/help/plugins-and-skills/overview).
LazyKimi's full-plugin route remains experimental until a fresh Work session
proves discovery, loading, hook behavior, native tool restrictions, and project
binding. Package load-check cannot establish those observations.

For the experimental full-plugin route, Work documents importing a repository
through its built-in Plugin Builder, which recognizes `kimi.plugin.json` and
marketplace indexes. After conversion and registration, install the selected
plugin from **Plugins → Personal**. Work documents availability in the current
conversation immediately after installation. Follow the approval steps for
each host-managed action and inspect the converted manifest and project binding
before use; this documented route has not established LazyKimi acceptance.
Keep the generated plugin source directory for future updates.
[Personal plugin guide](https://www.kimi.com/en/help/plugins-and-skills/create)

The `scripts/install-kimi-work.sh` helper is a skills-only recovery route;
its limited output does not describe the host's overall plugin capabilities.
Review its target directory before invoking it. Imported skills alone do not
activate this package's agents, hooks, commands, or MCP servers.

For dashboard access alone, configure `node` with these arguments in a
Work route that accepts local stdio:

```text
<absolute-plugin>/scripts/kimi-project-mcp.js status-dashboard --project <absolute-project> --dashboard-only
```

For a broader workflow, configure the required servers from run-ledger,
verification, status-dashboard, context-graph, code-intel, and docs:

```text
<absolute-plugin>/scripts/kimi-project-mcp.js <server> --project <absolute-project> --mode orchestrated
```

Confirm that the host supports local stdio and observe each connection before
claiming readiness. The global manifest cannot infer a user project from its
managed plugin working directory: unbound launches exit with a diagnostic.
Never set invented host environment variables to work around that boundary.
Work documents a confirmation prompt before loading bundled project MCP
services. This does not specify a supported configuration format or prove that
Work recognizes LazyKimi's exported connector; verify both in the selected build.
[Work release notes](https://www.kimi.com/en/help/kimi-work/release-notes)

Remove only assets whose ownership is established by a valid receipt or the
host's plugin manager. Preserve modified and unknown skill directories and
remove manually configured connectors through the host UI.

## Open the LazyKimi project dashboard from Work

Kimi Work 3.2.33 documents interactive chat widgets and its own Dashboard for
saved widgets. Its HTML artifact preview also lets you switch back to source.
Use those surfaces for Work-generated artifacts. The LazyKimi project
dashboard is served at a project-bound loopback address.

Use Work's Agent mode for ordinary tasks. Agent Swarm suits work with
independent deliverables that can be combined later, such as parallel source
reviews. Agree on each worker's deliverable and source references before
fanout, then reopen only the work affected by a change.
[Kimi Work modes](https://www.kimi.com/en/help/kimi-work/overview)

For a session without a verified local connector or browser route, start
the LazyKimi service for the project and open the returned loopback URL in
the system browser on the same machine. Enter the protected access key in
the dashboard's Connect form. If a signed-in Work browser is available,
check that it opens the same project and restores the selected plan after
reload before counting that host route as accepted.
[Kimi Work widgets](https://www.kimi.com/en/help/kimi-work/widgets) ·
[Kimi Work Dashboard](https://www.kimi.com/en/help/kimi-work/dashboard)

## Product identity and current acceptance

Kimi Work is Work mode in the general Kimi desktop client. Kimi Code Desktop is a separate coding application. Full plugin support in Work is an upstream capability; this package's full Work integration remains experimental. The fallback helper imports skills only, with explicit project-bound manual MCP connectors. See [the reviewed product surfaces](reference/kimi-product-surfaces.md) and [2026-10-02 audit](reference/platform-status-2026-10-02.md).
