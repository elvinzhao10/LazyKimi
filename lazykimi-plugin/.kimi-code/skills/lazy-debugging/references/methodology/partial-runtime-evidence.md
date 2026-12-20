# Partial Runtime Evidence — When You Cannot Execute the Real Operation

Read this when **runtime truth beats code reading** is in conflict with **you cannot run the actual operation**.

The skill's first invariant is "runtime state is the only source of truth." But sometimes the only state you can produce is a *partial* observation — the real call requires paid credits, a hardware device you don't have, network access through a corporate proxy, a production secret, or a customer dataset.

**Partial runtime evidence is still runtime evidence.** This reference tells you which partial signals to harvest and how to combine them so the conclusion is defensible.

---

## When this applies

Use this reference when ALL are true:

1. The bug or extraction question requires runtime confirmation (per skill invariant #1).
2. You attempted the obvious "just run it" path and it failed for reasons unrelated to the bug:
   - 401/402/403 from a paid API
   - "device not found" / "permission denied" / SIP block
   - Production-only credentials
   - Network isolation (air-gapped, behind VPN you don't have)
   - Time-of-day or quota limits
3. **Mocking the entire system** would defeat the verification — you specifically need evidence about how the *real* code behaves, not a stub.

If only #1 and #2 are true and you can mock cleanly, just mock and proceed. This file is for cases where mocking would invalidate the answer.

---

## The hierarchy of partial evidence (strongest first)

When you cannot capture the full outbound payload + full response, capture as much as possible from this list. **Evidence further down the list has more inference; evidence higher up is closer to ground truth.**

### Tier 1 — Pre-send / post-receive logs (best partial evidence)

The system you're investigating builds a request, then sends it. If the build step logs the assembled request **before** transmission, that log is ground truth for everything except the wire-level bytes (TLS, headers added by HTTP library, etc.).

```bash
# Maximize debug logging
APP_DEBUG=1 APP_LOG_LEVEL=debug APP_LOG_FILE=/tmp/trace.log ./target -x "minimal valid input" 2>&1 | head -200
```

Look for log lines like:
- `Building request: model=X, params={...}`
- `[provider] payload: {...}`
- `Sending to <url>: <serialized body>`

**Strength**: 95% of ground truth. Missing only wire-level transformations.

### Tier 2 — Local interception via proxy / shim

Run the real binary against a local proxy that records and (optionally) returns a canned response.

```bash
# mitmproxy approach
mitmproxy --listen-host 127.0.0.1 --listen-port 8888 --mode regular &
HTTPS_PROXY=http://127.0.0.1:8888 SSL_CERT_FILE=~/.mitmproxy/mitmproxy-ca-cert.pem ./target ...
# Now mitmproxy logs the actual TLS-decrypted request
```

```bash
# DYLD_INSERT_LIBRARIES / LD_PRELOAD shim approach
# Wrap the network call to log payload, return a fake 200
# See pwntools.md for shim examples
```

**Strength**: Wire-level ground truth, but requires the target to honor your proxy / preload.

### Tier 3 — Static extraction × runtime fingerprint cross-check

When you cannot send a request at all, you can still cross-check static analysis with whatever the binary does that *doesn't* require the real call:

- The binary builds the request — even if sending fails, the build step ran. Trace it (Tier 1).
- The binary writes a state file or cache — read it.
- The binary emits version-specific User-Agent strings; verify they match your static extraction.
- The binary's `--help` or `--version` output reveals build metadata; verify model lists / feature flags.

**Strength**: Disjoint evidence sources confirming the same fact. Two independent partial signals that agree are nearly as strong as one full observation.

### Tier 4 — Contrastive runtime under different inputs

If you can run with input variant A but not B, run A and reason about B from code:

```bash
# A: minimal trial input — works for free tier
./target --action=read --resource=local-file
# B: full inference call — paid tier required, blocked
# But the request-building code is shared between A and B!
# Capture A's logs, then inspect the code path for B and verify only the model/endpoint diff.
```

**Strength**: Confirms shared code paths; remaining gap is only the difference between A and B.

### Tier 5 — Vendor-published API logs / dashboard

If the operation succeeded earlier (before quota ran out, before access was revoked), the vendor's dashboard / audit log may show the request. Lower fidelity but still observed behavior.

**Strength**: Real wire data, but often summarized — token counts, status codes, no payload bodies.

### Tier 6 — Pure code reading with peer review

If literally none of the above is available, read the code carefully and submit it to **one verifier for skeptical review** (see "Independent Verifier" below). This is the weakest tier and you must explicitly mark conclusions as "unverified" in the journal.

---

## How to combine partial signals

A defensible conclusion **prefers two independent signals from different tiers**, with one exception: a complete Tier 2 wire-level capture is wire-level ground truth and can stand alone for request-shape claims (because the wire bytes are exactly what the remote received). For *behavioral* claims (what the system does next, what state it stores, what side effects it produces), still combine with another signal.

| Available evidence | Defensibility |
|---|---|
| Tier 1 + Tier 1 (same log, different lines) | weak — single source |
| Tier 1 + Tier 2 (debug log + proxy capture) | **strong** — independent confirmation |
| Tier 1 + Tier 3 (debug log + version output cross-check) | **strong** — disjoint sources |
| Tier 2 alone (full proxy capture) | strong **for request-shape claims only** — stands alone for "what bytes were sent". Add a second signal for response-handling or state claims. |
| Tier 3 + Tier 4 (cross-check + contrastive run) | medium — both partial |
| Tier 6 alone (code reading only) | **insufficient** — escalate or mark unverified |

Record in the journal:

```markdown
## Partial runtime evidence
### Question being verified
<the specific claim, e.g. "Opus 4.7 default effort is 'high'">

### Available signals
- Tier 1: debug log /tmp/trace.log line 47-49 shows `effort: "high"` ✓
- Tier 3: static extraction of m5T() function returns "high" for smart mode ✓
- Tier 6: code path verified by reading prompt-builder.js ✓

### Independence assessment
Tier 1 and Tier 3 are independent — the log was emitted by a different
code path than m5T() and would diverge if the static reading were wrong.

### Conclusion
VERIFIED via Tier 1 + Tier 3 agreement. No need to escalate.
```

If you cannot achieve a complete Tier 2 capture **or** two independent non-Tier-6 signals from the table above, **write an explicit note in the deliverable**:

> ⚠️ Partial-evidence finding. The full outbound payload could not be captured because [reason]. The conclusion rests on:
> - [signal A — tier and source]
> - [signal B — tier and source]
> A future verification should attempt [the missing tier] when [condition].

---

## Independent artifact review

When the deliverable needs independent acceptance, use one focused native
`Agent` call with the available `verifier` profile. Pass the original
criteria, artifact paths, the disputed claim, and its evidence. Ask the
verifier to inspect the deliverable and run the smallest independent check
needed for that claim. Ask for the result, evidence reference, and any
material gap. Add further checks when the evidence or required acceptance
contract calls for them.
