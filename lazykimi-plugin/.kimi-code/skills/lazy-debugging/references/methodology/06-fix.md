# Phase 6 + 7 — Root Cause Confirmation and Fix

A cause is not "confirmed" until you can toggle the bug by toggling the cause. Every other level of evidence is correlation, and correlation-driven fixes ship bugs.

---

## Phase 6 — Root Cause Confirmation

You are allowed to call the cause "confirmed" only when ALL THREE of these hold:

### 1. Captured runtime value matches the hypothesis exactly

Not "the value looks consistent with" — the value is exactly the value the hypothesis predicted. If your hypothesis was "baseUrl is api.anthropic.com despite ANTHROPIC_BASE_URL being set to a proxy", the captured value is literally `"https://api.anthropic.com"` in the debugger at the moment of the HTTP call.

### 2. Reproducible

Running the repro a second time yields the same observation. Flaky repros mean you haven't isolated the cause; you've isolated a symptom that sometimes appears when the cause does. Keep investigating.

### 3. Toggle proof (the one most skipped)

**Changing the value** (via debugger assignment, env override, or a speculative one-line patch) **makes the bug disappear — and reverting brings the bug back**.

If you can't toggle the bug by toggling the suspected cause, what you have is a correlation, not a mechanism. A correlation is a strong hypothesis, not a confirmed cause.

Examples of a valid toggle proof:

| Suspected cause | Toggle |
|---|---|
| Env var overrides library default, and the override is wrong | Unset the env var → bug goes away. Reset it → bug comes back. |
| Async task is not awaited | Add `await` → bug goes away. Remove `await` → bug comes back. |
| Third-party SDK uses hardcoded URL | Monkey-patch SDK to use env URL → bug goes away. Unpatch → bug comes back. |
| Race condition on shared state | Add a mutex → bug goes away under load. Remove mutex → bug comes back under load. |

If you can't construct a toggle proof, you haven't confirmed the cause. Run one more round.

### Update the journal

```markdown
## Root cause (confirmed <ISO timestamp>)
- Mechanism: <one paragraph, causal not correlational — the chain from cause to observable symptom>
- Evidence: <file:line of captured value | path to saved repro | address + register state>
- Toggle proof: "With <change X>, repro produces <good>. Reverting <change X>, repro produces <bad>."
- Fix scope: <files and approximate line count>
```

The "mechanism" field is the acid test. If you can't write the causal chain from cause to observable symptom as one paragraph, you don't yet understand the bug well enough to fix it.

---

## Phase 7 — Fix and check the behavior

Use the smallest reproducible scenario that exercises the cause. Run it on
the original behavior and after the fix. An existing test or a direct
workflow can supply both observations. Add a narrowly scoped regression
test when existing coverage would miss this failure or the repository
requires one.

Make the change at the responsible boundary. Run the focused check after
the final edit. Add integration or edge-case coverage when the change,
project rules, or a failed check warrants it. Reuse successful evidence
while its inputs and environment still match.

If missing observability caused repeat diagnostic work, consider a durable
signal through the project logger. Keep temporary prints, probes, and
breakpoints in the cleanup record. Save the root cause, final change, and
exact result where the caller can inspect them.
