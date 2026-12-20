# Package delivery

## 2.0.0 installation and upgrade checklist

[Host versions and observed compatibility](reference/host-status-2.0.0.md).

1. Select the supported route for your installed Kimi Code client. Use official host documentation for account configuration.
2. Select the checksummed versioned archive or immutable published source revision. Keep the previous package and its receipt for recovery.
3. Follow the durable lifecycle and native plugin or connector instructions below for the selected host. Keep existing user configuration and project records.
4. Start a fresh native session. Confirm the expected plugin or MCP connector is available. Open a disposable plan in the host browser using the returned local dashboard URL and access key.
5. Confirm project identity and one real workflow. Package readiness, live connector discovery, hosted execution and native browser rendering are separate observations.

### Install the versioned archive

The [v2.0.0 release page](https://github.com/elvinzhao10/LazyKimi/releases/tag/v2.0.0) provides immutable assets once published. Download `lazykimi-v2.0.0.tar.gz` and `SHA256SUMS` from that release. Verify the archive entry in `SHA256SUMS` before extracting or installing. The commands below use the local host installation path; keep the extracted directory or package prefix while referenced. Use a disposable workspace/profile for initial acceptance. The durable GitHub-pinned lifecycle is described separately below.

Extract the verified source archive into a retained directory. Native full-plugin installation uses the plugin manifest directly. To use the optional TypeScript CLI and export a dashboard-only connector, build it from the extracted source first:

```sh
cd "/absolute/path/to/extracted-release/lazykimi-plugin"
npm ci --ignore-scripts
npm run build
LAZYKIMI_PYTHON="/absolute/path/to/python3.12" node dist/index.js mcp --dashboard-only --project-root "/absolute/path/to/project"
```

Merge the returned entry into the project's `.kimi-code/mcp.json`. This export passed against the 2.0.0 candidate. For full plugin setup, the documented native interactive route is `/plugins install <absolute-plugin-directory>` in Kimi Code. The local 2.0.0 plugin also installed and appeared enabled in the isolated native CLI. Confirm full activation in your own fresh workspace.

After installation, inspect the exact plugin or connector in the selected host, open a local dashboard on a sample workspace, and reload it. Use the corresponding host uninstall/remove operation to leave the disposable profile clean, and retain the previous archive for rollback.




This page explains the deployment boundary in code terms. A plugin package
contains files a host may load; it does not contain the host's session state,
API keys, or connector process table.

Identify the exact client first: CLI, official VS Code extension, an ACP
editor, Kimi Code Desktop, or Kimi Work. See the
[product and acceptance guide](reference/kimi-product-surfaces.md).
Code Desktop and Work are different apps; shared Code configuration does not
prove shared LazyKimi acceptance.

## Copyable versus observed state

`lazykimi-plugin/` can be copied and checked in isolation. `lazykimi load-check`
inspects the selected package root, manifests, inventories, declarations,
executable scripts, and tooling contract. `lazykimi doctor` adds health
diagnostics. Neither command asks a host to install a plugin or open an MCP
connection.

The host is a second runtime. Kimi Code CLI chooses how `.kimi-code/` is
discovered, when hooks receive events, and when MCP launchers are spawned.
Kimi Work chooses how imported Skills are loaded and whether its Agent Swarm is
invoked. The package models that with declarations and tests; it deliberately
does not scan or mutate host-owned paths to infer success.

## Two evidence channels

```mermaid
flowchart LR
    Copy["copied package"] --> Check["load-check / doctor"] --> Ready["package readiness"]
    Host["selected host"] --> Session["new/reloaded session"] --> Live["observed integration"]
    Ready -. does not imply .-> Live
```

The first channel supports claims about package contents. The second supports
claims about host loading. Keeping the channels separate is what lets uninstall
be safe: package removal cannot guess where a host stored session or connector
data.

## Delivery surfaces

The public source is [LazyKimi on GitHub](https://github.com/elvinzhao10/LazyKimi).
Public source availability does not prove that a particular tag or release
asset is published. Durable onboarding verifies the selected official source
revision before promotion; preserve the existing installation if that source
is unavailable or fails integrity checks.

For the durable lifecycle, use Node 24 (recommended), 22, or 20 for core
compatibility, plus Git and Python 3.10+. After the official 2.0.0 tag is published, select and verify that release explicitly:

```bash
node lazykimi-plugin/scripts/lazykimi-lifecycle.js onboard \
  --source https://github.com/elvinzhao10/LazyKimi/tree/v2.0.0 \
  --install-root <absolute-install-root> --project <absolute-project> --json
```

The bare official URL uses the lifecycle's release selection. An explicit official
`/tree/<ref>` URL selects that branch or tag. The lifecycle validates
source and receipts before promotion, preserves prior releases on update,
and requires explicit SHA confirmation when an update changes revision without
changing version. It reports package readiness separately from host readiness.

Kimi Code CLI auto-discovers `.kimi-code/` when the project is opened. Kimi
Work supports full plugins; LazyKimi activation on that route remains
experimental until observed. Work may also use its documented Skills UI or a narrower local-skills import path.
The latter imports skills only; it is intentionally not represented as
automatic agent, hook, command, or MCP loading.

## Hook installation

Hooks are not auto-installed. Run the installer explicitly:

```bash
bash lazykimi-plugin/scripts/install-hooks.sh
```

The installer appends eight critical `[[hooks]]` entries to
the selected `KIMI_CODE_HOME/config.toml`, defaulting to
`~/.kimi-code/config.toml`. It is idempotent and does not overwrite existing
entries, provider/model/permission configuration, or any other host file. After
installation, restart the Kimi Code CLI session so the new hooks take effect.

## MCP configuration

`.kimi-code/mcp.json` declares six local MCP servers. Kimi Code CLI
auto-discovers this file when the project is opened. To inspect or modify MCP
registration interactively, use `/mcp` (list servers) and `/mcp-config`
(configure servers) inside a Kimi Code CLI session. The shipped template uses
the `__KIMI_PLUGIN_ROOT__` placeholder — Kimi does not interpolate environment
variables in `mcp.json` — and `lazykimi init` rewrites it to the absolute
`lazykimi-plugin/` directory and project paths with explicit `--project` and
`--mode` adapter arguments when the project route is initialized. Host plugin
cwd and environment do not supply project binding; unbound manifest launchers
fail closed. The full route and
connector specification is in
[reference/host-routes.md](reference/host-routes.md).

For the Kimi Work fallback, first confirm local stdio support, then add each `lazykimi-*` MCP connector manually through Kimi
Work's MCP configuration UI. The copied repository does not auto-register MCP
servers in Kimi Work.

## Verification commands

```bash
# From lazykimi-plugin/ after npm run build.
node dist/index.js load-check
node dist/index.js doctor
node dist/index.js verify --must-pass
```

`load-check` validates a bare extraction or fresh build on its own. `doctor`
is project-scoped and exits 1 with init guidance until `lazykimi init` has
bound the selected project; treat those failures as missing bindings, not
package defects.

Package readiness is not a host-readiness claim. Perform the applicable host
proof from the table in [lazykimi-evaluation.md](https://github.com/elvinzhao10/LazyKimi/blob/main/lazykimi-evaluation.md)
before relying on integration behavior.
