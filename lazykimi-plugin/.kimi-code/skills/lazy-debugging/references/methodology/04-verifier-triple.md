# Independent diagnostic review

Ask for a fresh perspective when observations conflict or a round produces
no new distinguishing evidence. Start with one independent review of the
unresolved question. Additional reviewers are useful when each owns a
distinct evidence source or can test a different assumption.

When the Kimi host exposes the LazyKimi `verifier` profile, dispatch
`Agent` with `subagent_type: "verifier"`, a short `description`, and the
`prompt` below. Keep `run_in_background` off if the next step needs the
answer immediately. Use `explore` for an independent read-only artifact
check when the verifier is unavailable. If neither route is available,
take a different evidence angle within the current session.

> Given the reproduced symptom and the linked evidence, challenge the
> leading explanation. Identify one overlooked assumption and specify the
> safest observable that would distinguish it from the current explanation.
> Return the evidence reference, expected outcomes, and remaining uncertainty.

Useful independent angles include a wrong runtime or stale artifact, a
boundary between components, and an assumed invariant. Select the angles
that remain unresolved. Compare the replies against observed state. Verify
the proposed discriminator before treating the reviewer’s explanation as
the cause. If a necessary condition depends on the user, follow the
[decision escalation guide](05-escalate.md).
