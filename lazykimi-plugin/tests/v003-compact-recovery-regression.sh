#!/usr/bin/env bash
# v003-compact-recovery-regression.sh
# v1.3.4 port: PreCompact/PostCompact carry context-recovery semantics —
# pre-compact.sh records a pre_compact ledger event on the active run;
# post-compact.sh writes a context-recovery checkpoint under
# .lazykimi/runs/<id>/checkpoints/, records a post_compact event, and
# re-anchors context via additionalContext. Without an active run both hooks
# stay silent no-ops (pre-compact) / reminder-only (post-compact). Fail-open.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

fail() { echo "FAIL: $1" >&2; exit 1; }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/lazykimi-compact-test.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

# 1. Seed a temp project with an active run (v1.3.4 state model).
mkdir -p "$TMP"
CWD="$TMP" bash "$PLUGIN_ROOT/scripts/state/create-run.sh" compact-test "compact recovery regression" >/dev/null \
  || fail "create-run failed"

EVENTS="$TMP/.lazykimi/runs/compact-test/events.jsonl"

# 2. PreCompact with no cwd in payload falls back to PWD; run hooks from $TMP.
cd "$TMP"
printf '{"hook_event_name":"PreCompact"}\n' | CWD="$TMP" bash "$PLUGIN_ROOT/hooks/pre-compact.sh" \
  || fail "pre-compact.sh exited non-zero"

grep -q '"event": *"pre_compact"' "$EVENTS" || fail "pre_compact ledger event missing"

# 3. PostCompact writes a checkpoint + ledger event + additionalContext reminder.
OUT=$(printf '{"hook_event_name":"PostCompact","cwd":"%s"}\n' "$TMP" | CWD="$TMP" bash "$PLUGIN_ROOT/hooks/post-compact.sh")
grep -q 'additionalContext' <<<"$OUT" || fail "post-compact must emit additionalContext: $OUT"
grep -Eq 'AGENTS|restoration' <<<"$OUT" || fail "post-compact must re-anchor project memory: $OUT"
grep -q '"event": *"post_compact"' "$EVENTS" || fail "post_compact ledger event missing"
CKPTS=$(find "$TMP/.lazykimi/runs/compact-test/checkpoints" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')
[ "$CKPTS" -ge 1 ] || fail "context-recovery checkpoint missing"

# 4. SessionStart stays advisory (strict JSON or nothing, always exit 0).
OUT=$(printf '{"hook_event_name":"SessionStart","cwd":"%s"}\n' "$TMP" | CWD="$TMP" bash "$PLUGIN_ROOT/hooks/session-start.sh")
grep -Eq '^[{].*additionalContext' <<<"$OUT" || fail "session-start must emit strict JSON additionalContext: $OUT"

# 5. Fail-open: hooks survive empty payloads and unknown projects.
printf '' | CWD="$TMP/nonexistent" bash "$PLUGIN_ROOT/hooks/pre-compact.sh" || fail "pre-compact must fail open"
printf '' | CWD="$TMP/nonexistent" bash "$PLUGIN_ROOT/hooks/post-compact.sh" >/dev/null 2>&1 || fail "post-compact must fail open"
printf 'not-json{{{' | CWD="$TMP" bash "$PLUGIN_ROOT/hooks/pre-compact.sh" >/dev/null 2>&1 || fail "pre-compact must fail open on malformed input"

echo "PASS: v003 compact recovery regression (v2.0.0 semantics)"

python3 - "$PLUGIN_ROOT" <<'PY'
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

plugin = Path(sys.argv[1])
is_kimi = (plugin / "kimi.plugin.json").is_file()
product = "lazykimi" if is_kimi else "lazyzcode"
hook = Path(os.environ.get("SESSION_START_UNDER_TEST", str(plugin / ("hooks/session-start.sh" if is_kimi else "scripts/hooks/session-start.sh"))))

with tempfile.TemporaryDirectory(prefix="lazy-session-history-") as directory:
    root = Path(directory)
    binary = root / "bin"
    binary.mkdir()
    wrapper = binary / "python3"
    wrapper.write_text('#!/usr/bin/env bash\nprintf "python3\\n" >> "$TRACE_FILE"\nexec "$REAL_PYTHON" "$@"\n')
    wrapper.chmod(0o755)
    env = dict(os.environ, PATH=str(binary) + os.pathsep + os.environ["PATH"], REAL_PYTHON=sys.executable, PYTHONDONTWRITEBYTECODE="1", CLAUDE_PLUGIN_ROOT=str(plugin))
    for key in ("ZCODE_PLUGIN_ROOT", "KIMI_PLUGIN_ROOT", "LAZYKIMI_PLUGIN_ROOT"):
        env.pop(key, None)

    def invoke(name, states):
        # Given an isolated project with ordered history and unchanged state bytes.
        project = root / name
        runs = project / ("." + product) / "runs"
        runs.mkdir(parents=True)
        for run_name, state in states:
            target = runs / run_name / "state.json"
            target.parent.mkdir(parents=True)
            target.write_bytes(state if isinstance(state, bytes) else json.dumps(state).encode())
        before = {str(path): path.read_bytes() for path in runs.rglob("state.json")}
        trace = root / (name + ".trace")
        trace.write_text("")
        # When the real declared hook receives SessionStart JSON.
        result = subprocess.run(["bash", str(hook)], input=json.dumps({"hook_event_name": "SessionStart", "source": "resume", "cwd": str(project)}), text=True, capture_output=True, cwd=plugin if is_kimi else project, env=dict(env, TRACE_FILE=str(trace), CLAUDE_PROJECT_DIR=str(project)), timeout=20)
        # Then protocol output remains advisory and project run records stay unchanged.
        assert result.returncode == 0, result.stderr
        payload = json.loads(result.stdout)
        assert set(payload) == {"hookSpecificOutput"}
        context = payload["hookSpecificOutput"]["additionalContext"]
        assert "SESSIONSTART_READINESS=full" in context
        assert before == {str(path): path.read_bytes() for path in runs.rglob("state.json")}
        return context, len(trace.read_text().splitlines())

    active = {"status": "active", "plan_name": "FIRST_MARKER", "progress": {"completed": 2, "total": 3}}
    small, small_processes = invoke("one-active", [("zz-active", active)])
    history = [(f"{index:03d}", {"status": "completed"}) for index in range(80)]
    large, large_processes = invoke("with-history", history + [("zz-active", active)])
    assert small == large
    assert large_processes == small_processes, ("history must not launch a process per run", small_processes, large_processes)
    print(f"PASS history process count remains constant: {small_processes} == {large_processes}")

    for status in ("active", "paused", "executing", "verifying", "reviewing"):
        context, _ = invoke(status, [("a", dict(active, status=status)), ("z", dict(active, plan_name="SECOND_MARKER"))])
        assert "FIRST_MARKER" in context and "SECOND_MARKER" not in context
        assert f"status: {status}, progress: 2/3" in context
    print("PASS first eligible run and all five recoverable statuses")

    invalid = [("00-json", b"{"), ("01-array", []), ("02-null", None), ("03-encoding", b"\xff"), ("04-deep", b"[" * 2000 + b"]" * 2000)]
    context, _ = invoke("invalid-and-paths", invalid + [(".hidden", dict(active, plan_name="HIDDEN_MARKER")), ("space and\nnewline", active)])
    assert "FIRST_MARKER" in context and "HIDDEN_MARKER" not in context
    print("PASS invalid records skipped, hidden excluded, spaces and newlines retained")

    context, _ = invoke("fallbacks", [("a", {"status": "active", "run_id": "RUN_ID_MARKER", "progress": None})])
    assert ("RUN_ID_MARKER" in context) == is_kimi
    assert "progress: ?/?" in context
    context, _ = invoke("checkboxes", [("a", dict(active, progress={"completed_checkboxes": 4, "total_checkboxes": 7, "completed": 99, "total": 99}))])
    assert "progress: 4/7" in context
    context, _ = invoke("empty", [])
    assert "FIRST_MARKER" not in context
    print("PASS product plan fallback, malformed progress, checkbox precedence, and empty history")
PY
