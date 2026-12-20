# Native adapter and lifecycle boundaries

Kimi's [agent documentation](https://www.kimi.com/code/docs/kimi-code-cli/customization/agents.html)
defines `tools`, `disallowedTools`, and `subagents` as native restrictions.
LazyKimi ships those fields, and rejects unsupported header keys rather than
presenting ignored model/effort/maxTurns/isolation/disallowed fields as
enforcement. Read-only workers cannot use Bash or mutation/delegation tools.
Verifier Bash/Write access supports running tests and writing evidence; its
shell permission boundary remains enforced separately by hooks.

The [plugin documentation](https://www.kimi.com/code/docs/kimi-code-cli/customization/plugins.html)
binds stdio launch cwd to the managed plugin root. It does not supply the
user's project directory. LazyKimi registers MCP through project configuration.
Use `lazykimi mcp --json --project-root /absolute/path/to/project` with the
native manifest, or `lazykimi init` to set up the standalone project route.
Both resolve absolute plugin and project paths into `kimi-project-mcp.js`
arguments. The adapter validates the project before invoking the shared server.
Concurrent projects have separate processes and state. Full native-host
activation requires a live observation.

For a dashboard-only project setup, use
`lazykimi mcp --dashboard-only --project-root /absolute/path/to/project`.
The export has one local stdio entry. The server advertises and accepts
only `dashboard_service`, and Kimi receives the same `enabledTools` allowlist. Kimi retains its usual
on-demand loading behavior. Merge the entry into the intended project's
`.kimi-code/mcp.json` and open a new trusted session.
[Kimi MCP settings](https://www.kimi.com/code/docs/en/kimi-code-cli/customization/mcp.html)

On Kimi CLI 2.10.0, a disposable project with a loopback test provider
loaded the exported declaration and exposed only `dashboard_service`
from this connector. Calling it returned the expected stopped status.
With native deferred loading enabled, the default export required
`select_tools` before the call; `--eager-dashboard` exposed the schema inline.
Both routes returned `stopped` using the local test provider. This establishes
CLI discovery and invocation only; signed-in Desktop remains unverified.

`init` preserves unknown and modified files, merges receipt-owned MCP keys,
and seeds only missing state. It records ownership for individual MCP keys,
so foreign declarations survive uninstall. An invalid existing receipt is
preserved and newly copied files are not adopted into it. Missing, empty,
malformed, unsupported, or unsafe receipts authorize no deletion. All receipt
entries, digests, sizes, path components, symlinks, and hardlinks are checked
before deletion begins. Modified entries stay in place. `--purge-state`
preserves state without receipt ownership. Host configuration follows
`KIMI_CODE_HOME`, defaulting to `~/.kimi-code`.
