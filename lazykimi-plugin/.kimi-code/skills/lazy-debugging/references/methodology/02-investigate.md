# Form and test hypotheses

Start with the reproduced symptom. Use a small set of plausible causes and
choose an observation that discriminates between them. Investigate a clear
localized failure directly. Split the work when separate evidence sources can
be checked concurrently, such as service logs and a disposable reproduction.

### Generate across orthogonal axes

Consider the axes that could change the diagnosis:

| Axis | Example framing |
|---|---|
| **User-code logic** | "The handler early-returns because condition X is unexpectedly true" |
| **Library/SDK behavior** | "The third-party client swallows the error and returns a stub" |
| **Environment/config** | "The env var is read at module-load time before it gets populated, so it's empty" |
| **Async/timing** | "The promise rejects (or goroutine panics) after the response is already sent" |
| **Silent side-effect** | "An earlier turn mutated shared state that the current turn inherits" |
| **Observability gap** | "The error is raised but suppressed before logging; it only exists as an unawaited rejection / ignored signal" |
| **Binary-level** (when applicable) | "The function we think is running is actually jumped over by a patched thunk / a different version loaded" |
| **Build-vs-runtime** | "The code we're reading is not the code that's running — stale build, wrong symlink, cached wheel, or dist/ ahead of src/" |

## Investigate

Use native Kimi `Agent` calls for independently owned evidence. Choose
`explore` for read-only artifact inspection. A runtime probe may need a role
with the appropriate tools. Give each worker the symptom, assigned hypothesis,
an exact observable, and the artifacts they may inspect. Keep a single owner
for shared runtime state and the debug journal.

For a fast prerequisite and slower independent work, send the slower scope
to a background Agent and run the prerequisite in the foreground. Release
the dependent when its inputs are observed. Collect background receipts
through native completion events, and read `TaskOutput` once if the result
is missing. For a wider split, use the host route in `lazy-collaborate`.

Record the source, exact value, and whether it supports or refutes each
claim. A useful new observation advances the investigation. If the current
angle stops producing new evidence, use [independent review](04-verifier-triple.md)
to find a distinguishing probe.
