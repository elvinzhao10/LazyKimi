import test from 'node:test';
import assert from 'node:assert/strict';
import { chmod, mkdir, readFile, symlink, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { fixture, plugin, processCall, testPython } from '../shared/dashboard-host/test/fixture.mjs';

test('copy_task_context uses the resolved Python when PATH python3 cannot run the producer bridge', async t => {
  const f = await fixture();
  try {
    const python = await processCall([testPython, '-c', 'import sys; print(sys.executable)']);
    assert.equal(python.code, 0, python.stderr);
    const shim = join(f.root, 'python-bin');
    await mkdir(shim);
    if (process.env.COPY_CONTEXT_PATH_PYTHON) {
      await symlink(process.env.COPY_CONTEXT_PATH_PYTHON, join(shim, 'python3'));
    } else {
      await writeFile(join(shim, 'python3'), '#!/bin/sh\ncase "$1" in *dashboard-bridge.py) echo PATH_PYTHON_CANNOT_RUN_BRIDGE >&2; exit 91 ;; esac\nexec "$COPY_CONTEXT_TEST_PYTHON" "$@"\n');
      await chmod(join(shim, 'python3'), 0o755);
    }
    const before = await readFile(f.statePath, 'utf8');
    const request = { jsonrpc: '2.0', id: 2, method: 'tools/call', params: { name: 'copy_task_context', arguments: {
      project_id: 'project:kimi', run_id: 'probe', parent_task_id: 'P', task_id: 'A', criterion_id: 'C1',
      attempt_id: 'copy:attempt', worker_id: 'copy:worker', plan_commands_file: join(f.run, 'commands.json'), command_index: 0,
    } } };
    const input = [{ jsonrpc: '2.0', id: 1, method: 'initialize', params: { protocolVersion: '2024-11-05', capabilities: {}, clientInfo: { name: 'copy-context-regression', version: '1' } } }, request]
      .map(value => JSON.stringify(value)).join('\n') + '\n';
    const result = await processCall(['bash', join(plugin, 'mcp/status-dashboard/server.sh')], input, {
      CWD: f.root, PATH: shim + ':' + process.env.PATH, COPY_CONTEXT_TEST_PYTHON: python.stdout.trim(),
      LAZYKIMI_PYTHON: python.stdout.trim(), LAZYKIMI_PYTHON_RESOLVED: '',
      LAZYKIMI_NODE: process.execPath,
    });
    t.diagnostic(JSON.stringify(result));
    assert.equal(result.code, 0, result.stderr);
    const replies = result.stdout.trim().split('\n').map(line => JSON.parse(line));
    const response = replies.find(reply => reply.id === 2);
    assert.equal(response.error, undefined, JSON.stringify(response));
    const context = JSON.parse(response.result.content[0].text);
    assert.equal(context.schema_version, 'lazykimi.producer-context.v1');
    assert.equal(context.task_id, 'A');
    assert.equal(context.criterion_id, 'C1');
    assert.equal(context.attempt_id, 'copy:attempt');
    assert.equal(await readFile(f.statePath, 'utf8'), before, 'copying must not consume or mutate run state');
  } finally { await f.cleanup(); }
});
