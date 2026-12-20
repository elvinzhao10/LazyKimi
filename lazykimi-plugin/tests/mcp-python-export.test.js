'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const test = require('node:test');
const plugin = path.resolve(__dirname, '..');
const cli = path.join(plugin, 'dist/index.js');
const serverName = 'lazykimi-status-dashboard';

function fixture(t) {
  const root = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'kimi-export-python-')));
  const project = path.join(root, 'project with spaces');
  const bin = path.join(root, 'bin');
  fs.mkdirSync(project); fs.mkdirSync(bin);
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  return { root, project, bin };
}

function exportConfig(project, flags = [], env = process.env) {
  return spawnSync(process.execPath, [cli, 'mcp', '--project-root', project, ...flags], {
    env, encoding: 'utf8', timeout: 15000,
  });
}

test('bound exports pin runtimes while preserving dashboard scope and deferred policy', t => {
  // Given an uninitialized workspace and the built CLI.
  const { project } = fixture(t);
  // When full, scoped and eager configurations are exported.
  const outputs = [[], ['--dashboard-only'], ['--dashboard-only', '--eager-dashboard']].map(flags => {
    const result = exportConfig(project, flags);
    assert.equal(result.status, 0, result.stderr);
    return JSON.parse(result.stdout).mcpServers;
  });
  // Then the selected runtimes survive both projections without widening scope.
  const [full, scoped, eager] = outputs;
  const python = full[serverName].env.LAZYKIMI_PYTHON;
  assert.ok(path.isAbsolute(python));
  assert.equal(spawnSync(python, ['-c', 'import sys; sys.exit(sys.version_info < (3, 10))']).status, 0);
  assert.equal(Object.keys(full).length, 6);
  for (const [name, entry] of Object.entries(full)) {
    if (name !== serverName) {
      assert.equal(entry.env, undefined);
      assert.equal(entry.command, 'node');
    }
  }
  for (const servers of outputs) {
    assert.equal(servers[serverName].command, process.execPath);
    assert.equal(servers[serverName].env.LAZYKIMI_NODE, process.execPath);
  }
  assert.deepEqual(Object.keys(scoped), [serverName]);
  assert.deepEqual(scoped[serverName].env, full[serverName].env);
  assert.deepEqual(scoped[serverName].enabledTools, ['dashboard_service']);
  assert.equal(scoped[serverName].deferred, undefined);
  assert.equal(eager[serverName].deferred, false);
  assert.deepEqual(eager[serverName].env, full[serverName].env);
  assert.deepEqual(fs.readdirSync(project), []);
});

test('unbound export remains available when the explicit Python override is unavailable', () => {
  // Given an unavailable explicitly selected interpreter.
  const env = { ...process.env, LAZYKIMI_PYTHON: '/nonexistent/lazykimi-python' };
  // When only the packaged declarations are requested.
  const result = spawnSync(process.execPath, [cli, 'mcp', '--json'], { env, encoding: 'utf8' });
  // Then the template remains unchanged and requires no interpreter resolution.
  assert.equal(result.status, 0, result.stderr);
  assert.deepEqual(JSON.parse(result.stdout), JSON.parse(fs.readFileSync(path.join(plugin, '.kimi-code/mcp.json'))));
});

test('bound export refuses an unavailable explicit Python override', t => {
  // Given an unavailable explicitly selected interpreter.
  const { project } = fixture(t);
  // When a project connector is requested.
  const result = exportConfig(project, ['--dashboard-only'], {
    ...process.env, LAZYKIMI_PYTHON: '/nonexistent/lazykimi-python',
  });
  // Then no unusable connector is emitted.
  assert.equal(result.status, 1);
  assert.equal(result.stdout, '');
  assert.match(result.stderr, /Python 3\.10\+/);
});

for (const pinnedNode of [true, false]) {
test(pinnedNode ? 'exported dashboard completes a project lifecycle under a minimal desktop PATH'
  : 'dashboard shell retains its existing PATH runtime fallback without a Node override', t => {
  // Given a named override available only in the exporting shell.
  const { root, project, bin } = fixture(t);
  const initial = exportConfig(project, ['--dashboard-only']);
  assert.equal(initial.status, 0, initial.stderr);
  const selected = JSON.parse(initial.stdout).mcpServers[serverName].env.LAZYKIMI_PYTHON;
  fs.symlinkSync(selected, path.join(bin, 'chosen-python'));
  const exported = exportConfig(project, ['--dashboard-only'], {
    ...process.env, PATH: `${bin}:${process.env.PATH}`, LAZYKIMI_PYTHON: 'chosen-python',
  });
  assert.equal(exported.status, 0, exported.stderr);
  const entry = JSON.parse(exported.stdout).mcpServers[serverName];
  assert.ok(path.isAbsolute(entry.env.LAZYKIMI_PYTHON));
  for (const [name, executable] of [['bash', '/bin/bash'], ['dirname', '/usr/bin/dirname']]) {
    fs.symlinkSync(executable, path.join(bin, name));
  }
  const env = { HOME: root, PATH: bin, PYTHONDONTWRITEBYTECODE: '1', ...entry.env };
  assert.equal(spawnSync('/bin/bash', ['-c', 'command -v python3'], { env }).status, 1);
  if (!pinnedNode) {
    fs.symlinkSync(process.execPath, path.join(bin, 'node'));
    delete env.LAZYKIMI_NODE;
  }
  const projectId = 'project:kimi-export';
  const initialized = spawnSync(process.execPath, [path.join(plugin, 'shared/dashboard-host/project.mjs'),
    'init', '--project-root', project, '--project-id', projectId, '--actor', 'test:export'], {
    env: { ...env, PATH: process.env.PATH }, encoding: 'utf8', timeout: 15000,
  });
  assert.equal(initialized.status, 0, initialized.stderr);
  const request = (id, action) => ({ jsonrpc: '2.0', id, method: 'tools/call',
    params: { name: 'dashboard_service', arguments: { action, project_id: projectId } } });
  const session = [{ jsonrpc: '2.0', id: 1, method: 'initialize', params: {} },
    { jsonrpc: '2.0', id: 2, method: 'tools/list' }, request(3, 'start'), request(4, 'status'), request(5, 'stop')];
  // When the exported entry runs from the plugin cwd with the selected runtime environment.
  const result = spawnSync(entry.command, entry.args, { cwd: plugin, env, encoding: 'utf8', timeout: 30000,
    input: session.map(JSON.stringify).join('\n') + '\n' });
  // Then it exposes only the lifecycle tool and starts, reports and stops that project.
  assert.equal(result.status, 0, result.error?.message ?? result.stderr);
  const replies = result.stdout.trim().split('\n').map(line => JSON.parse(line));
  assert.equal(replies.length, 5);
  assert.equal(replies[0].result.serverInfo.name, 'status-dashboard');
  assert.deepEqual(replies[1].result.tools.map(tool => tool.name), ['dashboard_service']);
  const outcomes = replies.slice(2).map(reply => {
    assert.equal(reply.error, undefined, JSON.stringify(reply));
    return JSON.parse(reply.result.content[0].text);
  });
  assert.equal(outcomes[0].identity.projectId, projectId);
  assert.equal(outcomes[1].identity.pid, outcomes[0].identity.pid);
  assert.equal(outcomes[2].cleanup, 'verified-absent');
});
}

test('full exported dashboard resolves explicit and latest runs without python3 on PATH', t => {
  // Given a bound export and an active run, with Python available only by its absolute override.
  const { root, project, bin } = fixture(t);
  const exported = exportConfig(project);
  assert.equal(exported.status, 0, exported.stderr);
  const entry = JSON.parse(exported.stdout).mcpServers[serverName];
  for (const [name, executable] of [['bash', '/bin/bash'], ['dirname', '/usr/bin/dirname']]) {
    fs.symlinkSync(executable, path.join(bin, name));
  }
  const env = { HOME: root, PATH: bin, PYTHONDONTWRITEBYTECODE: '1', ...entry.env };
  assert.equal(spawnSync('/bin/bash', ['-c', 'command -v python3'], { env }).status, 1);
  const run = path.join(project, '.lazykimi/runs/run-latest');
  fs.mkdirSync(run, { recursive: true });
  fs.writeFileSync(path.join(run, 'state.json'), JSON.stringify({ run_id: 'run-latest',
    status: 'running', updated_at: '2026-12-12T00:00:00Z', tasks: [], verification_gates: [] }));
  // When show_run_status selects explicit and inferred runs through the exported connector.
  const requests = [{ run_id: 'run-latest' }, {}].map((arguments_, index) => ({
    jsonrpc: '2.0', id: index + 1, method: 'tools/call',
    params: { name: 'show_run_status', arguments: arguments_ },
  }));
  const result = spawnSync(entry.command, entry.args, { cwd: plugin, env, encoding: 'utf8', timeout: 15000,
    input: requests.map(JSON.stringify).join('\n') + '\n' });
  // Then the nested latest-run shell and state recovery return the selected run.
  assert.equal(result.status, 0, result.error?.message ?? result.stderr);
  const replies = result.stdout.trim().split('\n').map(line => JSON.parse(line));
  assert.deepEqual(replies.map(reply => reply.id), [1, 2]);
  for (const reply of replies) {
    assert.equal(reply.error, undefined, result.stdout);
    assert.equal(JSON.parse(reply.result.content[0].text).run_id, 'run-latest');
  }
});
