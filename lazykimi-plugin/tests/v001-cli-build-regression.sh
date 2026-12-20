#!/usr/bin/env bash
# v001-cli-build-regression.sh
# Verify `npm run build` succeeds and the CLI entrypoint is usable.
set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/lazykimi-cli-build.XXXXXX")"

cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

fail() { echo "FAIL: $1" >&2; exit 1; }

cd "$PLUGIN_ROOT"
[ -f package.json ] || fail "package.json missing"
[ -d node_modules ] || fail "node_modules missing (run npm ci first)"

# 1. Build (tsc only, no network required).
npm run build >"$TMP/build.log" 2>&1 \
  || { cat "$TMP/build.log" >&2; fail "npm run build failed"; }

# 2. Entrypoint produced.
[ -f dist/index.js ] || fail "dist/index.js not produced by build"
head -1 dist/index.js | grep -q '^#!' \
  || fail "dist/index.js missing shebang"

# 3. CLI --help prints usage and exits 0.
node dist/index.js --help >"$TMP/help.out" 2>&1 || fail "CLI --help exited non-zero"
grep -q 'Usage: lazykimi' "$TMP/help.out" || fail "CLI --help missing usage line"
grep -q 'init' "$TMP/help.out" || fail "CLI --help missing init command"
grep -q 'doctor' "$TMP/help.out" || fail "CLI --help missing doctor command"

# 4. Unknown command exits non-zero (graceful, not a crash).
if node dist/index.js no-such-command >"$TMP/bad.out" 2>&1; then
  fail "unknown command was accepted"
fi
grep -q 'Unknown command' "$TMP/bad.out" || fail "unknown command did not report error"

# 5. The exported project binding is valid JSON and launches from an unrelated cwd.
PROJECT="$TMP/project with spaces __KIMI_MCP_MODE__"
mkdir "$PROJECT"
node dist/index.js mcp --json --project-root "$PROJECT" --mcp-mode direct > "$TMP/mcp.json"
node dist/index.js mcp --dashboard-only --project-root "$PROJECT" --mcp-mode direct > "$TMP/dashboard-only.json"
if node dist/index.js mcp --json --project-root relative >"$TMP/bad-mcp.out" 2>&1; then
  fail "relative project MCP binding was accepted"
fi
if node dist/index.js mcp --dashboard-only >"$TMP/bad-dashboard.out" 2>&1; then
  fail "unbound dashboard-only export was accepted"
fi
node - "$TMP/mcp.json" "$TMP/dashboard-only.json" "$PROJECT" "$PLUGIN_ROOT" <<'JS'
const assert = require('node:assert/strict');
const { readFileSync, realpathSync, readdirSync } = require('node:fs');
const { spawnSync } = require('node:child_process');
const [, , configPath, dashboardPath, project, caller] = process.argv;
const { mcpServers } = JSON.parse(readFileSync(configPath, 'utf8'));
assert.equal(Object.keys(mcpServers).length, 6);
assert.deepEqual(readdirSync(project), [], 'configuration export is read-only');
const dashboard = mcpServers['lazykimi-status-dashboard'];
assert.deepEqual(dashboard.args.slice(-4), ['--project', realpathSync(project), '--mode', 'direct']);
const scoped = JSON.parse(readFileSync(dashboardPath, 'utf8')).mcpServers;
assert.deepEqual(scoped, { 'lazykimi-status-dashboard': {
  command: dashboard.command, args: [...dashboard.args, '--dashboard-only'], env: dashboard.env, enabledTools: ['dashboard_service'],
} });
const input = [
  { jsonrpc: '2.0', id: 1, method: 'initialize', params: {} },
  { jsonrpc: '2.0', id: 2, method: 'tools/list', params: {} },
  { jsonrpc: '2.0', id: 3, method: 'tools/call', params: { name: 'project', arguments: {} } },
  { jsonrpc: '2.0', id: 4, method: 'project', params: {} },
].map(value => JSON.stringify(value)).join('\n') + '\n';
const [entry] = Object.values(scoped);
const launched = spawnSync(entry.command, entry.args, { cwd: caller, env: { ...process.env, ...entry.env }, input, encoding: 'utf8', timeout: 10000 });
assert.equal(launched.status, 0, launched.stderr);
const [handshake, tools, refused, rawRefused] = launched.stdout.trim().split('\n').map(line => JSON.parse(line));
assert.equal(handshake.result.serverInfo.name, 'status-dashboard');
assert.deepEqual(tools.result.tools.map(tool => tool.name), entry.enabledTools);
assert.equal(refused.error.code, -32602);
assert.equal(rawRefused.error.code, -32602);
JS

echo "v001 cli-build regression: PASS"
