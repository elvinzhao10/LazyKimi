#!/usr/bin/env bash
set -euo pipefail
die() {
  printf 'LazyKimi MCP launcher: %s\n' "$1" >&2
  exit 2
}

SOURCE_PATH="${BASH_SOURCE[0]}"
case "$SOURCE_PATH" in
  /*) ;;
  *) SOURCE_PATH="$PWD/$SOURCE_PATH" ;;
esac
SCRIPT_DIR="$(cd -P -- "$(dirname -- "$SOURCE_PATH")" 2>/dev/null && pwd -P)" || die "cannot locate launcher"
PLUGIN_ROOT="$(cd -P -- "$SCRIPT_DIR/../.." 2>/dev/null && pwd -P)"
case "$PLUGIN_ROOT" in
  /*) ;;
  *) die "plugin root must be absolute: $PLUGIN_ROOT" ;;
esac
[ -d "$PLUGIN_ROOT" ] || die "plugin root not found: $PLUGIN_ROOT"
DASHBOARD_ONLY=0
case "${1:-}" in
  "") [ "$#" -eq 0 ] || die "unexpected dashboard arguments" ;;
  --dashboard-only) [ "$#" -eq 1 ] || die "unexpected dashboard arguments"; DASHBOARD_ONLY=1 ;;
  *) die "unexpected dashboard arguments" ;;
esac
DASHBOARD_TOOL='{"name":"dashboard_service","description":"Open or manage the local browser dashboard for a project, optionally bound to a run","inputSchema":{"type":"object","properties":{"action":{"enum":["start","status","stop","open"]},"project_id":{"type":"string"},"run_id":{"type":"string"},"port":{"type":"integer","minimum":1,"maximum":65535}},"required":["action","project_id"]}}'
source "$PLUGIN_ROOT/mcp/profile-gate.sh"
LAZYKIMI_PYTHON_RESOLVED="$(type -P -- "${LAZYKIMI_PYTHON_RESOLVED:-}")" || die "Python 3.10+ is required"
export LAZYKIMI_PYTHON_RESOLVED
export LAZYSERIES_PROJECT_PYTHON="$LAZYKIMI_PYTHON_RESOLVED"
# Keep protocol and run-state helpers on the canonical interpreter.
python3() { "$LAZYKIMI_PYTHON_RESOLVED" "$@"; }
if lazykimi_require_mcp_profile "status-dashboard"; then
  :
else
  profile_status=$?
  if [ "$profile_status" -eq 3 ]; then
    exec "$LAZYKIMI_PYTHON_RESOLVED" -B "$PLUGIN_ROOT/mcp/deferred-server.py" "status-dashboard"
  fi
  exit "$profile_status"
fi
RAW_CWD="${CWD:-$PWD}"
[ -n "$RAW_CWD" ] || die "project CWD is required: set CWD"
case "$RAW_CWD" in
  /*) ;;
  *) RAW_CWD="$PWD/$RAW_CWD" ;;
esac
[ -d "$RAW_CWD" ] && [ ! -L "$RAW_CWD" ] || die "project CWD is unavailable: $RAW_CWD"
CWD="$(cd -P -- "$RAW_CWD" 2>/dev/null && pwd -P)" || die "cannot resolve project CWD: $RAW_CWD"
export CWD
source "$PLUGIN_ROOT/scripts/state/state-paths.sh"
NOTIFICATION=0

request_header() {
  python3 -c '
import json, math, sys
try:
    request = json.load(sys.stdin)
except ValueError:
    print("parse")
    raise SystemExit
valid_id = lambda value: value is None or isinstance(value, str) or (isinstance(value, int) and not isinstance(value, bool)) or (isinstance(value, float) and math.isfinite(value))
if not isinstance(request, dict) or request.get("jsonrpc") != "2.0" or not isinstance(request.get("method"), str) or request["method"].startswith("rpc.") or ("id" in request and not valid_id(request["id"])):
    print("invalid")
    raise SystemExit
method = request["method"]
call = "direct"
if method == "tools/call":
    params = request.get("params")
    if not isinstance(params, dict) or not isinstance(params.get("name"), str) or not isinstance(params.get("arguments", {}), dict):
        call = "invalid"
    else:
        call = "tool"
        method = params["name"]
# Keep the shell framing separate from text supplied by the caller.
if any(char in method for char in ("\n", "\r", "\0")):
    method = "invalid method name"
print("request" if "id" in request else "notification")
print(json.dumps(request.get("id")))
print(call)
print("=" + method)
' <<< "$INPUT"
}

protocol_error() {
  python3 - "$1" "$2" <<'PYEOF'
import json
import sys

print(json.dumps({"jsonrpc": "2.0", "id": None, "error": {"code": int(sys.argv[1]), "message": sys.argv[2]}}))
PYEOF
}
reply() {
  [ "$NOTIFICATION" = 1 ] && return 0
  python3 - "$ID_JSON" "$1" <<'PYEOF'
import json
import sys

print(json.dumps({"jsonrpc": "2.0", "id": json.loads(sys.argv[1]), "result": json.loads(sys.argv[2])}))
PYEOF
}
reply_tool() {
  [ "$NOTIFICATION" = 1 ] && return 0
  python3 - "$ID_JSON" "$1" <<'PYEOF'
import json
import sys

value = json.loads(sys.argv[2])
print(json.dumps({"jsonrpc": "2.0", "id": json.loads(sys.argv[1]), "result": {"content": [{"type": "text", "text": json.dumps(value)}]}}))
PYEOF
}

err() {
  [ "$NOTIFICATION" = 1 ] && return 0
  local code="-32603"
  if [ "$1" = "-32602" ]; then
    code="$1"
    shift
  fi
  python3 - "$ID_JSON" "$code" "$1" <<'PYEOF'
import json
import sys

print(json.dumps({"jsonrpc": "2.0", "id": json.loads(sys.argv[1]), "error": {"code": int(sys.argv[2]), "message": sys.argv[3]}}))
PYEOF
}
param_raw() { python3 -c "import sys,json; d=json.load(sys.stdin); p=d.get('params',{}); a=p.get('arguments',p); print(a.get('$1',''))" 2>/dev/null <<<"$INPUT"; }
param_json() { python3 -c "import sys,json; d=json.load(sys.stdin); p=d.get('params',{}); a=p.get('arguments',p); v=a.get('$1'); print(json.dumps(v) if v is not None else '')" 2>/dev/null <<<"$INPUT"; }
resolve_run() {
  local rid="${1:-$(CWD="$CWD" source "$PLUGIN_ROOT/scripts/state/latest-run.sh" 2>/dev/null || echo "")}"
  [ -n "$rid" ] || return 1
  state_require_run_dir "$CWD" "$rid" || return 1
  state_recover_transaction "$STATE_RUN_DIR" || return 1
  state_require_existing_run_file "$STATE_RUN_DIR/state.json" "state file" || return 1
  echo "$STATE_RUN_DIR/state.json"
}

while IFS= read -r INPUT || [ -n "$INPUT" ]; do
REQUEST_HEADER=$(request_header)
{
  IFS= read -r REQUEST_KIND
  case "$REQUEST_KIND" in
    parse) protocol_error -32700 "Parse error"; continue ;;
    invalid) protocol_error -32600 "Invalid Request"; continue ;;
    notification) NOTIFICATION=1 ;;
    request) NOTIFICATION=0 ;;
  esac
  IFS= read -r ID_JSON
  IFS= read -r CALL_KIND
  IFS= read -r METHOD
} <<< "$REQUEST_HEADER"
METHOD=${METHOD#=}
if [ "$CALL_KIND" = invalid ]; then
    err -32602 "tools/call requires object params with string name and object arguments"
    continue
fi

if [ "$CALL_KIND" = tool ]; then
    if [ "$DASHBOARD_ONLY" = "1" ] && [ "$METHOD" != "dashboard_service" ]; then
        err -32602 "dashboard-only connector exposes dashboard_service"
        continue
    fi
elif [ "$DASHBOARD_ONLY" = "1" ]; then
    case "$METHOD" in
        ping|initialize|tools/list) ;;
        *) err -32602 "dashboard-only connector requires an MCP dashboard_service call"; continue ;;
    esac
fi

case "$METHOD" in
  ping) reply '{}' ;;
  initialize)
    reply '{"protocolVersion":"2024-11-05","capabilities":{"tools":{}},"serverInfo":{"name":"status-dashboard","version":"2.0.0"}}'
    ;;
  tools/list)
    if [ "$DASHBOARD_ONLY" = "1" ]; then
      reply '{"tools":['"$DASHBOARD_TOOL"']}'
      continue
    fi
      reply '{"tools":[
      {"name":"show_run_status","description":"Show current run status","inputSchema":{"type":"object","properties":{"run_id":{"type":"string"}}}},
      {"name":"show_task_graph","description":"Show task dependency graph","inputSchema":{"type":"object","properties":{"run_id":{"type":"string"}},"required":["run_id"]}},
      {"name":"show_verification_matrix","description":"Show verification gate results","inputSchema":{"type":"object","properties":{"run_id":{"type":"string"}},"required":["run_id"]}},
      {"name":"show_pending_approvals","description":"Show pending human gates and reviews","inputSchema":{"type":"object","properties":{"run_id":{"type":"string"}}}},
      '"$DASHBOARD_TOOL"',
      {"name":"copy_task_context","description":"Copy a validated native Kimi producer context without executing or consuming it","inputSchema":{"type":"object","properties":{"project_id":{"type":"string"},"run_id":{"type":"string"},"parent_task_id":{"type":"string"},"task_id":{"type":"string"},"criterion_id":{"type":"string"},"attempt_id":{"type":"string"},"worker_id":{"type":"string"},"plan_commands_file":{"type":"string"},"command_index":{"type":"integer","minimum":0}},"required":["project_id","run_id","parent_task_id","task_id","criterion_id","attempt_id","worker_id","plan_commands_file","command_index"]}},
      {"name":"project","description":"Typed project tools over the local bound project. Start with project.context (omit project_id) to discover exact project_id, revisions, plan and source IDs. All other actions require explicit project_id. Use the dedicated visualize tool for routine Canvas changes, source.edit for advanced document edits. Never write registered source directly. Native delivery and approval stay unobserved until reported by Kimi.","inputSchema":{"type":"object","properties":{"action":{"type":"string","enum":["project.read","project.change.preview","project.change.apply","project.reconcile.request","plan.create","plan.edit","plan.transition","run.request","run.cancel.request","artifact.register","source.map","source.edit.preview","source.edit","source.adopt","project.context"]},"project_id":{"type":"string","description":"Exact project_id from project.context. Optional only for project.context."},"request":{"type":"object","description":"Commands require command_id and expected_revision at request root, operation fields inside payload. Source edits require authority, source_id, expected_sha256, expected_source_revision, and edits. One widget edit per call with explicit kind and widget; replacement uses unique widget.title. Prefer visualize for these routine updates. Text edits can be batched. Preview changes nothing; save exact preview input payload with a new command_id, advance only after saved receipt.","properties":{"command_id":{"type":"string"},"expected_revision":{"type":"integer","minimum":0},"payload":{"type":"object","properties":{"authority":{"type":"string"},"source_id":{"type":"string"},"expected_sha256":{"type":"string"},"expected_source_revision":{"type":"integer","minimum":1},"edits":{"type":"array","items":{"type":"object","properties":{"kind":{"type":"string","enum":["set_task_state","set_task_text","rename_heading","move_section","set_plan_widget","insert_plan_widget"]},"anchor_id":{"type":"string"},"item":{"type":"integer","minimum":0},"state":{"enum":["checked","unchecked"]},"text":{"type":"string"},"widget":{"type":"object","properties":{"type":{"type":"string"},"title":{"type":"string"}},"required":["type","title"]},"title":{"type":"string"},"before_anchor_id":{"type":["string","null"]},"line":{"type":"integer","minimum":0}},"required":["kind"],"additionalProperties":false},"description":"Source edit operations. Exactly one edit per widget change; use visualize for routine widget edits. Other text edits may be batched."}}}}}},"required":["action"]}},
      {"name":"visualize","description":"Save one structured widget in a registered plan source. Use project.context without project_id first to discover exact project_id and source_id. Provide explicit authority. A unique matching widget title is updated; a new title is inserted. Existing source modifications or duplicate titles are refused. No revisions, line numbers, or raw file writes needed. Returns a saved receipt and current source/project revisions.","inputSchema":{"type":"object","properties":{"project_id":{"type":"string"},"source_id":{"type":"string"},"widget":{"type":"object","description":"Stored Canvas widget. Use exact supported type and title. Metrics uses items (label,value,unit?,context?); trend uses unit,labels,series (label,values); decision uses choices,selected (zero-based integer),rationale. Other types follow VISUALIZATIONS.md. For HTML use only the restricted semantic HTML contract.","properties":{"type":{"type":"string","enum":["note","html","checklist","table","milestones","board","decision","workflow","evidence","metrics","trend"]},"title":{"type":"string"},"items":{"type":"array","items":{"type":"object","properties":{"label":{"type":"string"},"value":{"type":"number"},"unit":{"type":"string"},"context":{"type":"string"},"text":{"type":"string"},"checked":{"type":"boolean"},"date":{"type":"string"},"status":{"enum":["planned","in_progress","blocked","done"]},"owner":{"type":"string"},"artifact_id":{"type":"string"}},"additionalProperties":false}},"unit":{"type":"string"},"labels":{"type":"array","items":{"type":"string"}},"series":{"type":"array","items":{"type":"object","properties":{"label":{"type":"string"},"values":{"type":"array","items":{"type":"number"}}},"required":["label","values"],"additionalProperties":false}},"choices":{"type":"array","items":{"type":"object","properties":{"label":{"type":"string"},"tradeoff":{"type":"string"}},"required":["label"],"additionalProperties":false}},"selected":{"type":"integer","minimum":0},"rationale":{"type":"string"},"text":{"type":"string"},"html":{"type":"string"},"columns":{"type":"array","items":{"type":"string"}},"rows":{"type":"array","items":{"type":"array","items":{"type":"string"}}},"steps":{"type":"array","items":{"type":"object","properties":{"id":{"type":"string"},"label":{"type":"string"},"task_id":{"type":"string"},"depends_on":{"type":"array","items":{"type":"string"}},"note":{"type":"string"}},"required":["id","label"],"additionalProperties":false}}},"required":["type","title"],"additionalProperties":false},"authority":{"type":"string","description":"User authorization for this plan update."}},"required":["project_id","source_id","widget","authority"],"additionalProperties":false}}
    ]}'
    ;;
  show_run_status)
    SF=$(resolve_run "$(param_raw "run_id")") || { err "invalid or unsafe run_id"; continue; }
    if ! RESULT=$(PLUGIN_ROOT="$PLUGIN_ROOT" python3 - "$SF" 2>/dev/null <<'PYEOF'
import json,sys,os,subprocess
with open(sys.argv[1]) as f: s=json.load(f); t=s.get('tasks',[]); d=sum(1 for x in t if x.get('status')=='done')
g=s.get('verification_gates',[]); gd=sum(1 for x in g if x.get('status')=='passed')
plugin_root=os.environ['PLUGIN_ROOT']
project_root=os.environ['CWD']
authority=os.path.relpath(os.path.join(os.path.dirname(sys.argv[1]), 'completion-authority.json'), project_root)
version=json.load(open(os.path.join(plugin_root, 'tooling', 'package.json')))['version']
completed=subprocess.run([os.environ.get('LAZYKIMI_NODE') or 'node', os.path.join(plugin_root, 'scripts', 'completion-assessment.js'), '--root', project_root, '--authority', authority, '--package-version', version, '--remediation', 'show_run_status'], text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False)
assessment=json.loads(completed.stdout)
if not isinstance(assessment, dict) or assessment.get('status') not in (
    'ready', 'blocked', 'stale', 'uninitialized', 'not-applicable'
) or not isinstance(assessment.get('reason_code'), str):
    raise ValueError('Invalid completion assessment')
if completed.returncode != int(assessment['status'] != 'ready'):
    raise ValueError('Completion assessment exited unexpectedly')
r={'status':s.get('status',''),'persisted_status':s.get('status',''),'completion_assessment':assessment,'objective':s.get('objective',''),'tasks_done':d,'tasks_total':len(t),'verification_gates':f'{gd}/{len(g)}','review_status':s.get('review_status',''),'iteration_count':s.get('iteration_count',0),'last_checkpoint':s.get('last_checkpoint',''),'run_id':s.get('run_id','')}
# v1.0.3 W3.5: append adaptive explanation when an adaptive block is present.
adaptive = s.get('adaptive')
if isinstance(adaptive, dict):
    tooling_dir = os.path.join(os.environ.get('PLUGIN_ROOT',''), 'tooling')
    if tooling_dir not in sys.path:
        sys.path.insert(0, tooling_dir)
    try:
        from lazykimi_adaptive_explanation import format_adaptive_explanation
        r['adaptive_explanation'] = format_adaptive_explanation(s)
        r['adaptive_mode'] = adaptive.get('mode','')
        r['adaptive_escalation_count'] = adaptive.get('escalationCount', 0)
    except Exception as e:
        r['adaptive_explanation_error'] = str(e)
print(json.dumps(r))
PYEOF
    ); then
      err "Run status assessment unavailable"
      continue
    fi
    reply_tool "$RESULT"
    ;;
  show_task_graph)
    SF=$(resolve_run "$(param_raw "run_id")") || { err "invalid or unsafe run_id"; continue; }
    RESULT=$(python3 - "$SF" <<'PYEOF'
import json,sys
with open(sys.argv[1]) as f: s=json.load(f); t=s.get('tasks',[]); n=[{'id':x.get('id',''),'title':x.get('title',''),'status':x.get('status','')} for x in t]; e=[{'from':d,'to':x.get('id','')} for x in t for d in x.get('depends_on',[])]; print(json.dumps({'nodes':n,'edges':e}))
PYEOF
)
    reply_tool "$RESULT"
    ;;
  show_verification_matrix)
    SF=$(resolve_run "$(param_raw "run_id")") || { err "invalid or unsafe run_id"; continue; }
    RESULT=$(python3 - "$SF" <<'PYEOF'
import json,sys
with open(sys.argv[1]) as f: s=json.load(f); g=[{'name':x.get('name',''),'status':x.get('status',''),'result':x.get('result','')} for x in s.get('verification_gates',[])]; print(json.dumps(g))
PYEOF
)
    reply_tool "$RESULT"
    ;;
  show_pending_approvals)
    SF=$(resolve_run "$(param_raw "run_id")") || { err "invalid or unsafe run_id"; continue; }
    RESULT=$(python3 - "$SF" <<'PYEOF'
import json,sys
with open(sys.argv[1]) as f: s=json.load(f); p=[g for g in s.get('human_gates',[]) if g.get('status','')=='pending']
if s.get('review_status','')=='pending': p.append({'name':'review','status':'pending','result':''})
print(json.dumps({'status': 'unknown', 'source': 'persisted_snapshot', 'live_approval_tracking': False, 'pending': p}))
PYEOF
)
    reply_tool "$RESULT"
    ;;
  dashboard_service)
    if ! BINDING=$(python3 -c '
import json, re, sys
params = json.load(sys.stdin).get("params")
args = params.get("arguments", params) if isinstance(params, dict) else None
if not isinstance(args, dict):
    sys.exit("dashboard_service requires action and project_id")
project = args.get("project_id", "")
action = args.get("action", "")
if not action or not isinstance(project, str) or not project or any(c in project for c in "\r\n\0"):
    sys.exit("dashboard_service requires action and project_id")
if action not in ("start", "status", "stop", "open"):
    sys.exit("invalid dashboard service action")
run = args.get("run_id", "")
if "run_id" in args and (not isinstance(run, str) or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_-]{0,127}", run)):
    sys.exit("invalid dashboard service run_id")
port = str(args.get("port", ""))
if any(c in port for c in "\r\n\0"):
    sys.exit("dashboard service port must be an integer from 1 to 65535")
print(action, project, run, port, ".", sep="\n")
' 2>&1 <<<"$INPUT"); then
      err -32602 "$BINDING"
      continue
    fi
    {
      IFS= read -r ACTION
      IFS= read -r PROJECT_ID
      IFS= read -r RID
      IFS= read -r PORT
    } <<< "$BINDING"
    [ -n "$LAZYKIMI_PYTHON_RESOLVED" ] || { err "dashboard service requires Python 3.10+"; continue; }
    SERVICE_ARGS=("$ACTION" --project-root "$CWD" --project-id "$PROJECT_ID" --python "$LAZYKIMI_PYTHON_RESOLVED")
    if [ -n "$RID" ]; then
      resolve_run "$RID" >/dev/null || { err "invalid or unsafe run_id"; continue; }
      SERVICE_ARGS+=(--run-id "$RID")
    fi
    if [ -n "$PORT" ]; then
      case "$PORT" in *[!0-9]*) err -32602 "dashboard service port must be an integer from 1 to 65535"; continue ;; esac
      if [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then err -32602 "dashboard service port must be an integer from 1 to 65535"; continue; fi
    fi
    [ -n "$PORT" ] && SERVICE_ARGS+=(--port "$PORT")
    if ! RESULT=$("${LAZYKIMI_NODE:-node}" "$PLUGIN_ROOT/shared/dashboard-host/cli.mjs" "${SERVICE_ARGS[@]}" 2>&1); then
      err "$RESULT"; continue
    fi
    reply_tool "$RESULT"
    ;;
  copy_task_context)
    PROJECT_ID=$(param_raw "project_id"); RID=$(param_raw "run_id"); PARENT=$(param_raw "parent_task_id"); TASK=$(param_raw "task_id")
    CRITERION=$(param_raw "criterion_id"); ATTEMPT=$(param_raw "attempt_id"); WORKER=$(param_raw "worker_id")
    COMMANDS=$(param_raw "plan_commands_file"); INDEX=$(param_raw "command_index")
    [ -n "$PROJECT_ID" ] && [ -n "$RID" ] && [ -n "$PARENT" ] && [ -n "$TASK" ] && [ -n "$CRITERION" ] && [ -n "$ATTEMPT" ] && [ -n "$WORKER" ] && [ -n "$COMMANDS" ] && [ -n "$INDEX" ] || { err -32602 "copy_task_context requires complete binding"; continue; }
    resolve_run "$RID" >/dev/null || { err "invalid or unsafe run_id"; continue; }
    if ! RESULT=$("${LAZYKIMI_NODE:-node}" "$PLUGIN_ROOT/shared/dashboard-host/producers.mjs" context --python "$LAZYKIMI_PYTHON_RESOLVED" --project-root "$CWD" --project-id "$PROJECT_ID" --run-id "$RID" --actor "mcp:status-dashboard" --parent-task-id "$PARENT" --task-id "$TASK" --criterion-id "$CRITERION" --attempt-id "$ATTEMPT" --worker-id "$WORKER" --plan-commands-file "$COMMANDS" --command-index "$INDEX" 2>&1); then
      err "$RESULT"; continue
    fi
    reply_tool "$RESULT"
    ;;
  visualize)
    PROJECT_ID=$(param_raw "project_id")
    [ -n "$PROJECT_ID" ] || { err -32602 "visualize requires project_id; discover it with project.context"; continue; }
    REQUEST=$(python3 -c 'import sys,json; d=json.load(sys.stdin); p=d.get("params",{}); a=dict(p.get("arguments",p)); a.pop("project_id",None); print(json.dumps(a))' <<<"$INPUT")
    if ! RESULT=$(printf '%s' "$REQUEST" | "${LAZYKIMI_NODE:-node}" "$PLUGIN_ROOT/shared/dashboard-host/project.mjs" project.visualize --project-root "$CWD" --project-id "$PROJECT_ID" --actor "mcp:status-dashboard" 2>&1); then
      err "$RESULT"; continue
    fi
    reply_tool "$RESULT"
    ;;
  project)
    ACTION=$(param_raw "action"); PROJECT_ID=$(param_raw "project_id"); REQUEST=$(param_json "request")
    [ -n "$ACTION" ] && { [ -n "$PROJECT_ID" ] || [ "$ACTION" = "project.context" ]; } || { err -32602 "project requires action and project_id (except project.context)"; continue; }
    case "$ACTION" in
      project.read|project.change.preview|project.change.apply|project.reconcile.request|plan.create|plan.edit|plan.transition|run.request|run.cancel.request|artifact.register|source.map|source.edit.preview|source.edit|source.adopt|project.context) ;;
      *) err -32602 "unknown project action"; continue ;;
    esac
    PROJECT_ARGS=(--project-root "$CWD" --project-id "$PROJECT_ID" --actor "mcp:status-dashboard")
    if ! RESULT=$(printf '%s' "$REQUEST" | "${LAZYKIMI_NODE:-node}" "$PLUGIN_ROOT/shared/dashboard-host/project.mjs" "$ACTION" ${PROJECT_ARGS[@]+"${PROJECT_ARGS[@]}"} 2>&1); then
      err "$RESULT"; continue
    fi
    reply_tool "$RESULT"
    ;;
  *)
    err "unknown method: $METHOD"
    ;;
esac
done
