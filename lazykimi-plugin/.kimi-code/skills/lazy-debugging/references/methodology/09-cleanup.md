# Cleanup and final verification

Use the debug journal to remove task-owned instrumentation and fixtures.
Restore only the recorded temporary edits. Check the affected paths against
their initial state and preserve unrelated user changes and generated
evidence the task needs. Confirm that the sessions, apps, or temporary
listeners started for this task have stopped. Use their exact identities
rather than process-name patterns or shared scratch-directory globs.

Check the original failing scenario and preserve the before/after result.
Reuse a passing observation when the final code, input, and environment
match. Run any broader checks required by the change or repository, and
record unresolved coverage explicitly. Retain the journal or relevant
excerpt when the caller needs evidence or the investigation may resume.

In the handoff, state the observed cause, the changed behavior, and the
focused evidence. Report any remaining blocker or task-owned resource.
