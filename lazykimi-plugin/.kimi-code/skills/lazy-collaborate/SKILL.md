---
name: lazy-collaborate
description: "Coordinate a swarm on work that splits into independent deliverables. Use for explicit team or swarm requests and cross-dependent parallel work that benefits from worker handoffs."
whenToUse: "Use when the user requests a swarm or team, or when independent work needs worker-to-worker handoffs."
---

# Collaborate on parallel work

Choose direct work, parallel tools, a small split, or a native team/workflow
based on ready outcomes, dependency depth, shared writes, and overhead. Honor
the requested workflow. Give workers the outcome, owned scope, dependencies,
relevant references, and the smallest check that proves their result. Let
them choose methods and repair within scope. Isolate overlapping writes.

1. **Size and refill the team.** Start independent outcomes together and
   expand when distinct work is ready. Group short related checks with an
   owner who has the context. Prioritize prerequisites. On hosts that release
   results only at batch end, keep fast prerequisites out of slow unrelated
   batches. Refill freed slots, split newly independent work, or reduce
   delegation when integration costs dominate.
2. **Delegate within one budget.** Share active-worker, total-spawn, time,
   and depth limits. A branch can work locally or delegate distinct child
   outcomes where the host permits it. The branch owns its join. On flat
   hosts, propose child work for the lead to dispatch. Use host controls
   for scheduling and avoid shell-launching agents to simulate nesting.
3. **Send handoffs to the affected owner.** Use native peer messages when
   exposed to the sender and lead relays otherwise. Peer messaging and
   nesting are separate capabilities. Address the actual consumer once.
   Use its result or artifact as receipt; retry only a missing or rejected
   handoff after native settlement. Share decision-changing updates in this form:

   ```text
   REF: brief.md@v3, scope section
   STATE: region A confirmed, region B unresolved
   NEXT: update the summary for region A
   ```

   Include decision-changing constraints. The lead can join accepted values
   directly when synthesis is trivial. Delegate substantial dependent work;
   pass accepted inputs with literal source IDs and locations; reread only missing or disputed facts.
   Confirm the previous writer stopped before transferring ownership.
4. **Accept current results.** Check artifact identity, input revisions,
   scope, and the focused check and result before releasing dependents.
   Record changing owners, results, and unresolved issues in the existing
   plan or board. On revision, mark only affected consumers and joins stale.
   Resume their owners with the changed inputs and retain independent
   accepted results. A late result for an old revision stays stale.
   For a linked dashboard plan, give one authorized writer the changed
   facts and evidence references. Refresh the user-visible canvas when a
   decision, dependency or verified result changes. Use the native visualization
   tool for a single titled widget when exposed; its saved receipt is sufficient.
5. **Check what matters.** Match the check to the output: behavior for code,
   units and tolerances for engineering, source support for research, brief
   and rendering for writing, totals and unmatched IDs for reconciliation,
   or state and handoff for operations. For calculations or builds, include a boundary case derived from the brief, independent of the implementation. Record provenance. Add
   wider checks when required by the project, a disputed fact, a failure,
   material risk, or a release milestone. Give each routine result one
   useful acceptance check without assigning an automatic reviewer.
6. **Close or resume cleanly.** Stop dispatch at acceptance or the shared
   limit and report outstanding work. Wait on native events; a timeout,
   acknowledgment, or appearing file does not establish completion.
   After restart verify retained results and native worker state before
   retrying side effects. Close task-owned workers, sessions, and apps.

## Native route

For unlike scopes, use independent native `Agent` calls in the same message; specify the exposed read-only profile for research (`explore` on tested CLI 2.10.0). Keep returned IDs and use `resume` for affected workers. Deeper delegation requires a native role allowlist. Lead relays handoffs when peer messaging is not exposed. Use the configured subagent model pool only when advertised.

Use `AgentSwarm` only in user-enabled Swarm mode (`/swarm` on CLI or selected desktop mode). A mode-off result means no worker started: immediately fall back to ordinary parallel `Agent` calls. With Swarm enabled, return one `AgentSwarm` call, using explicit `subagent_type`, `items`, and `prompt_template` with `{{item}}`; the default role may be coder. The tested read-only Swarm profile is `explorer`. The batch returns after its items finish, so keep fast prerequisites outside slower batches. Use a bounded number of items (the native ceiling is 128, with uncapped ramp unless the environment configures a cap). Combine ready new items and affected `resume_agent_ids` where useful. Preserve literal input IDs in each return.

For a short gating prerequisite, run foreground `Agent` alongside independent background Agents when the lead has useful work. Native completion notifications carry results; use `TaskOutput` if missing, `TaskList` for uncertainty, or opt-in `WaitFor` when available. Use native `TaskStop` for a running task with the required approval. Print mode has no default worker timeout, so honor the explicit project time budget.

With user-enabled Tower and exposed `TowerExec`, reuse missions and batch disjoint scopes. Set `survey` for read-only findings (zero diff, no merge), `artifact` for deliverable files, or `build` for code. Artifact acceptance covers the exact committed tip; changed tips need fresh acceptance. Tower owns build review and merge gates. Release consumers on actual delivery; native merge dependencies permit early worker spawn. Workers are leaves and the coordinator owns new splits and integration. Use `/tower status` or `/tasks` rather than repeated model polling. Stopped workers stay stopped until explicitly redirected. Finish or abandon task missions, use `/tower teardown` for eligible worktrees, then `/tower off` when the task owns that Tower session. If Tower tools were enabled mid-session but are not exposed, use an already-authorized fresh session or ordinary Agents.

In Kimi Work's selected native Agent Swarm, give the coordinator outcomes, dependencies and artifact handoffs; let it schedule within the selected mode.

[Kimi tools](https://www.kimi.com/code/docs/en/kimi-code-cli/reference/tools.html) · [Tower](https://www.kimi.com/code/docs/en/kimi-code-cli/guides/tower.html)
