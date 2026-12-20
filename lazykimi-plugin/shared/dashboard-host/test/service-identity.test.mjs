import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { mkdtemp, readFile, realpath, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { sign, started } from '../service-identity.mjs';
import { processCall } from './fixture.mjs';

const mac = process.platform === 'darwin' && existsSync('/usr/bin/sandbox-exec');
const python = process.env.LAZYSERIES_PROJECT_PYTHON || 'python3';
const identity = new URL('../service-identity.mjs', import.meta.url).href;
const helper = fileURLToPath(new URL('../service-process-start.py', import.meta.url));
const recipe = '(version 1) (allow default) (deny process-exec (literal "/bin/ps"))';
const sandbox = script => processCall(['/usr/bin/sandbox-exec', '-p', recipe,
  process.execPath, '--input-type=module', '-e', script], '', { LAZYSERIES_PROJECT_PYTHON: '/missing-default-python' });

test('ordinary process inspection does not require Python', async () => {
  // Given: a live process and an unavailable optional fallback executable.
  const expected = await started(process.pid);
  // When: the normal process inspector succeeds.
  const actual = await started(process.pid, '/missing-selected-python');
  // Then: its identity remains unchanged and missing processes remain absent.
  assert.ok(expected);
  assert.equal(actual, expected);
  assert.equal(await started(2147483647, '/missing-selected-python'), null);
});

test('macOS fallback preserves the process start identity with the selected Python', { skip: !mac }, async () => {
  // Given: a sandbox that denies ps and an invalid default Python.
  const expected = await started(process.pid);
  // When: the real selected Python reads the same live and absent process IDs.
  const result = await sandbox(`const { started } = await import(${JSON.stringify(identity)});
    console.log(JSON.stringify([await started(${process.pid}, ${JSON.stringify(python)}),
      await started(2147483647, ${JSON.stringify(python)})]));`);
  // Then: sandbox and ordinary identities agree exactly.
  assert.equal(result.code, 0, result.stderr);
  assert.deepEqual(JSON.parse(result.stdout), [expected, null]);
});

test('macOS fallback fails closed when selected Python is unavailable', { skip: !mac }, async () => {
  // Given: denied ps and an unavailable explicitly selected Python.
  // When: process identity inspection is attempted.
  const result = await sandbox(`const { started } = await import(${JSON.stringify(identity)});
    try { await started(${process.pid}, '/missing-selected-python'); process.exitCode = 1; }
    catch (error) { console.log(JSON.stringify({ code: error.code })); }`);
  // Then: no process identity is invented.
  assert.equal(result.code, 0, result.stderr);
  assert.equal(JSON.parse(result.stdout).code, 'IDENTITY_INSPECTION_FAILED');
});

test('macOS helper rejects invalid PID input', { skip: !mac }, async () => {
  // Given: invalid process identifiers at the command boundary.
  for (const pid of ['1', '-1', '2147483648', 'invalid']) {
    // When: the helper is invoked directly.
    const result = await processCall([python, '-I', '-B', helper, pid]);
    // Then: invalid inputs cannot produce a process identity.
    assert.equal(result.code, 65, result.stderr);
    assert.equal(result.stdout, '');
  }
});

for (const sandboxed of [false, true]) {
  test(`project lifecycle preserves receipt ownership ${sandboxed ? 'with ps denied' : 'with ordinary inspection'}`, {
    skip: sandboxed && !mac,
  }, async () => {
    // Given: an isolated initialized project and the chosen process inspector.
    const root = await realpath(await mkdtemp(join(tmpdir(), 'dashboard-identity-')));
    const host = fileURLToPath(new URL('../', import.meta.url));
    const binding = ['--project-root', root, '--project-id', 'project:identity'];
    const environment = { LAZYSERIES_PROJECT_PYTHON: python };
    const call = (action, selectedPython = python) => processCall([
      ...(sandboxed ? ['/usr/bin/sandbox-exec', '-p', recipe] : []),
      process.execPath, join(host, 'service.mjs'), action, ...binding, '--python', selectedPython,
    ], '', environment);
    let live;
    try {
      const initialized = await processCall([process.execPath, join(host, 'project.mjs'), 'init',
        ...binding, '--actor', 'test:identity', '--python', python], '', environment);
      assert.equal(initialized.code, 0, initialized.stderr);
      // When: the actual service starts, validates receipts and shuts down.
      const launched = await call('start');
      assert.equal(launched.code, 0, launched.stderr);
      live = JSON.parse(launched.stdout);
      assert.equal(live.identity.started, await started(live.identity.pid));
      const status = await call('status');
      assert.equal(status.code, 0, status.stderr);
      assert.deepEqual(JSON.parse(status.stdout).identity, live.identity);
      if (sandboxed) {
        const unavailable = await call('status', '/missing-selected-python');
        assert.equal(unavailable.code, 65);
        assert.equal(JSON.parse(unavailable.stderr).code, 'IDENTITY_INSPECTION_FAILED');
      }
      const receiptPath = join(dirname(live.credential_file), 'receipt.json');
      const original = await readFile(receiptPath, 'utf8');
      try {
        for (const patch of [{ started: 'unrelated-process-start' }, { pid: 99999999 }]) {
          const receipt = JSON.parse(original);
          Object.assign(receipt.identity, patch);
          receipt.signature = sign(await readFile(live.credential_file, 'utf8'), receipt.identity);
          const forged = JSON.stringify(receipt);
          await writeFile(receiptPath, forged);
          const refused = await call('stop');
          assert.equal(refused.code, 65);
          assert.equal(JSON.parse(refused.stderr).code, 'IDENTITY_MISMATCH');
          assert.equal(await readFile(receiptPath, 'utf8'), forged);
          assert.equal(await started(live.identity.pid), live.identity.started);
        }
      } finally { await writeFile(receiptPath, original); }
      const stopped = await call('stop');
      // Then: only the authenticated matching process exits and the receipt is absent.
      assert.equal(stopped.code, 0, stopped.stderr);
      assert.equal(JSON.parse(stopped.stdout).cleanup, 'verified-absent');
      assert.equal(await started(live.identity.pid), null);
      assert.equal(existsSync(receiptPath), false);
      assert.deepEqual(JSON.parse((await call('status')).stdout), { status: 'stopped' });
      live = null;
    } finally {
      if (live) await call('stop');
      await rm(root, { recursive: true, force: true });
    }
  });
}
