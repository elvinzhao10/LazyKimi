#!/usr/bin/env bash
# LazyKimi — hooks installer (config.toml route)
#
# Appends LazyKimi [[hooks]] entries to KIMI_CODE_HOME/config.toml (default
# ~/.kimi-code/config.toml) with ABSOLUTE
# paths to the project's hook scripts. Use this when you cloned the repo and
# ran `lazykimi init` but did NOT install as a plugin via /plugins install
# (plugin manifest hooks auto-activate from kimi.plugin.json).
#
# Idempotent: skips entries whose command string is already present in
# config.toml. A backup config.toml.bak is written before the first modification.
set -euo pipefail

PROJECT_ROOT="${PWD:-}"
CONFIG_DIR="${KIMI_CODE_HOME:-${HOME}/.kimi-code}"
CONFIG_FILE="$CONFIG_DIR/config.toml"

usage() {
  cat <<'EOF'
Usage: bash install-hooks.sh [--project-root <path>] [--help]

Appends LazyKimi [[hooks]] entries to KIMI_CODE_HOME/config.toml (default
~/.kimi-code/config.toml) with ABSOLUTE
paths to <project>/.kimi-code/hooks/<name>.sh so hooks resolve regardless of
CWD when Kimi Code CLI invokes them.

Options:
  --project-root <path>   Project where LazyKimi hooks were installed via
                          `lazykimi init` (default: $PWD). The script looks
                          for hook scripts under <path>/.kimi-code/hooks/
                          (installed location) and falls back to <path>/hooks/
                          (plugin source layout).
  --help, -h              Show this help message and exit 0.

Idempotent: skips entries whose command string is already present in
config.toml. A backup config.toml.bak is written before the first new entry
is appended. Kimi Code CLI 2.10.0 watches hook configuration when file
watching is enabled. Use /reload when watching is disabled.

Events wired (the critical 8 — exactly the events carrying v2.0.0
  gating semantics per contracts/kimi-hook-consumers.v1.json; the 8 advisory
  events activate only through the plugin manifest route):
  SessionStart, UserPromptSubmit, PreToolUse (Bash), PostToolUse,
  PostToolUseFailure, Stop, PermissionRequest, PermissionResult.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --project-root)
      shift
      if [ $# -eq 0 ]; then
        echo "install-hooks.sh: --project-root requires a value" >&2
        exit 1
      fi
      PROJECT_ROOT="$1"
      shift
      ;;
    --project-root=*) PROJECT_ROOT="${1#--project-root=}"; shift ;;
    *) echo "install-hooks.sh: unknown argument: $1" >&2; usage >&2; exit 1 ;;
  esac
done

if [ -z "$PROJECT_ROOT" ]; then
  echo "install-hooks.sh: --project-root is required (or run from the project root)" >&2
  exit 1
fi

# Resolve to absolute path
if [ ! -d "$PROJECT_ROOT" ]; then
  echo "install-hooks.sh: project root not found: $PROJECT_ROOT" >&2
  exit 1
fi
PROJECT_ROOT="$(cd -- "$PROJECT_ROOT" && pwd)"
PACKAGE_ROOT="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"

# Hook scripts live in <project>/.kimi-code/hooks/ after `lazykimi init`.
# Fall back to <project>/hooks/ (plugin source layout) so the script also
# works against a cloned plugin root for testing.
HOOKS_DIR=""
if [ -d "$PROJECT_ROOT/.kimi-code/hooks" ]; then
  HOOKS_DIR="$PROJECT_ROOT/.kimi-code/hooks"
elif [ -d "$PROJECT_ROOT/hooks" ]; then
  HOOKS_DIR="$PROJECT_ROOT/hooks"
else
  echo "install-hooks.sh: hooks directory not found." >&2
  echo "  Looked for: $PROJECT_ROOT/.kimi-code/hooks/" >&2
  echo "  Looked for: $PROJECT_ROOT/hooks/" >&2
  echo "  Run \`lazykimi init --target <project>\` first to copy hook scripts." >&2
  exit 1
fi

# Define the critical 8 hooks: event:matcher:script:timeout
# (the 8 advisory hooks in the manifest are plugin-only and not wired here;
# the split matches contracts/kimi-hook-consumers.v1.json; the matcher is a
# regex-like alternation, so ':' separates fields — '|' belongs to the matcher)
HOOKS=(
  "SessionStart::session-start.sh:10"
  "UserPromptSubmit::user-prompt-submit.sh:5"
  "PreToolUse:Write|Edit|Bash:pre-tool-use.sh:5"
  "PostToolUse::post-tool-use.sh:5"
  "PostToolUseFailure::post-tool-use-failure.sh:5"
  "Stop::stop-gate.sh:10"
  "PermissionRequest::permission-request.sh:5"
  "PermissionResult::permission-result.sh:5"
)

# Verify all 8 hook scripts exist
MISSING=0
for entry in "${HOOKS[@]}"; do
  IFS=':' read -r _ _ script _ <<< "$entry"
  if [ ! -f "$HOOKS_DIR/$script" ]; then
    echo "install-hooks.sh: missing hook script: $HOOKS_DIR/$script" >&2
    MISSING=$((MISSING + 1))
  fi
done
if [ "$MISSING" -gt 0 ]; then
  echo "install-hooks.sh: $MISSING hook script(s) missing in $HOOKS_DIR." >&2
  echo "  Run \`lazykimi init --target <project>\` first to copy hook scripts." >&2
  exit 1
fi

# Publish the complete configuration at once so the native file watcher
# receives all hook rules together.
python3 - "$CONFIG_FILE" "$HOOKS_DIR" "$PACKAGE_ROOT" "${HOOKS[@]}" <<'PYTHON'
import json
import os
import shlex
import shutil
import sys
import tempfile
from pathlib import Path

config = Path(sys.argv[1]).resolve()
config.parent.mkdir(parents=True, exist_ok=True)
hooks = Path(sys.argv[2])
runtime = shlex.quote(sys.argv[3])
runtime_variable = "LAZYKIMI_HOOK_RUNTIME_ROOT="
runtime_events = {"SessionStart", "UserPromptSubmit", "Stop"}
original = config.read_bytes() if config.exists() else None
text = (original or b"").decode("utf-8")
added = repaired = skipped = 0
for spec in sys.argv[4:]:
    event, matcher, script, timeout = spec.split(":")
    script_path = str(hooks / script)
    invocation = shlex.join(["bash", script_path])
    if event in runtime_events:
        invocation = f"{runtime_variable}{runtime} {invocation}"
    command = "command = " + json.dumps(invocation, ensure_ascii=False)
    lines = text.splitlines(keepends=True)
    if any(line.rstrip("\r\n") == command for line in lines):
        skipped += 1
        continue
    previous = {
        'command = "bash ' + script_path + '"',
        "command = " + json.dumps(shlex.join(["bash", script_path]), ensure_ascii=False),
    }
    for index, line in enumerate(lines):
        entry = line.rstrip("\r\n")
        matches = entry in previous
        if not matches and event in runtime_events and entry.startswith('command = "' + runtime_variable):
            try:
                tokens = shlex.split(json.loads(entry.removeprefix("command = ")))
                matches = len(tokens) == 3 and tokens[1:] == ["bash", script_path]
            except ValueError:
                pass
        if matches:
            lines[index] = command + line[len(entry):]
            text = "".join(lines)
            repaired += 1
            break
    else:
        if text and not text.endswith("\n"):
            text += "\n"
        text += "[[hooks]]\n"
        text += "event = " + json.dumps(event) + "\n"
        if matcher:
            text += "matcher = " + json.dumps(matcher) + "\n"
        text += f"{command}\ntimeout = {timeout}\n\n"
        added += 1

if added or repaired:
    with tempfile.NamedTemporaryFile(dir=config.parent, prefix=".hooks-", delete=False) as handle:
        temporary = Path(handle.name)
        handle.write(text.encode("utf-8"))
    try:
        current = config.read_bytes() if config.exists() else None
        if current != original:
            raise SystemExit("Hook configuration changed during setup. Run the installer again.")
        if original is not None:
            backup = config.with_name(config.name + ".bak")
            shutil.copy2(config, backup)
            shutil.copymode(config, temporary)
            print(f"Backup written to {backup}")
        os.replace(temporary, config)
    finally:
        temporary.unlink(missing_ok=True)
print(f"Added {added} new [[hooks]] entries to {config} ({skipped} already present, {repaired} repaired).")
if added or repaired:
    print("Kimi Code CLI 2.10.0 watches config.toml when file watching is enabled. Use /reload when needed.")
PYTHON
