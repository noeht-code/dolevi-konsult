# Development Bridge v0.6.0 — controlled correction design

Status: PROPOSED / NOT IMPLEMENTED / NOT EXECUTION VERIFIED
Base: develop/1.10.0 at 263c8327413d9d92685521596e3c9d321b311b20
Scope: disposable fixtures only. No application edits.

## Preserved baseline
- v0.5.0 AUT-0501..0508 passed on Windows in restricted pilot scope; see POLLING_PILOT.md and docs/HANDOVER.md.
- Existing approval is single-use, body-hash-bound and base-bound. It authorizes exactly the initial pilot, never a retry.
- Keep exclusive worker lock, consumed queue entries, persistent task claims, isolated temporary clone, scope checks, draft PR only, no merge, no auto-update.
- Existing v0.5 scripts must remain unchanged for regression comparison.
- Cleanup and failure handling after Codex are not fully integration-verified; do not imply otherwise.

## Proposed state machine
INITIAL_APPROVED -> INITIAL_RUNNING -> INITIAL_TESTING
INITIAL_TESTING -> PASS -> DRAFT_PR
INITIAL_TESTING -> FAIL_TEST -> AWAIT_CORRECTION_APPROVAL
AWAIT_CORRECTION_APPROVAL -> CORRECTION_APPROVED -> CORRECTION_RUNNING -> CORRECTION_TESTING
CORRECTION_TESTING -> PASS -> DRAFT_PR
CORRECTION_TESTING -> FAIL -> STOPPED
Any security/scope/base/approval failure -> STOPPED (never retryable).
Any crash/timeout/unknown failure -> MANUAL_REVIEW (never auto-retry).
No automatic retry on process failure; no retry without explicit local authorization.

## Proposed correction authorization
- New, distinct approval record bound to issue number, original task hash, exact failing test evidence digest, immutable base commit, attempt=2, fixture scope and expiry.
- Display proposed correction and test evidence locally; require explicit JA.
- Re-fetch task and revalidate authorization and base immediately before running.
- Persist consumed correction approval before execution. Never reuse initial approval or consume approval for another task.
- Preserve exclusive lock and per-task claim. Recovery after crash requires manual review, not replay.
- Fail closed on malformed/missing evidence, altered task, changed base, or ambiguous state.

## Independent tests
- Tests are fixed, trusted and outside agent-editable fixture scope.
- Validate allowed path, file type, symlink/reparse status, exact diff and expected fixture content independently of agent message.
- Ensure no push/PR on failed tests; after successful tests create draft PR only.
- Restrict Codex to disposable fixture workspace; no real customer data, secrets, backups, arbitrary commands, or production paths.
- Minimize public reporting: stage, attempt, outcome, test identifiers, cleanup status; no raw agent output.

## Proposed acceptance tests (not yet run)
AUT-0601: deterministic injected fixture failure is detected.
AUT-0602: sanitized failure evidence is recorded.
AUT-0603: correction does not start without distinct local JA.
AUT-0604: exactly one authorized correction attempt; no third attempt.
AUT-0605: hash, base, allowed scope and fixed independent tests revalidated.
AUT-0606: correction failure stops with no publication and safe cleanup/report.
AUT-0607: passing correction yields draft PR containing only expected fixture.
AUT-0608: no automatic merge, app changes, or bypass of v0.5 security.
Additional negatives: altered issue after approval, expired approval, reused approval, stale base, malicious path/symlink, test tampering, worker contention, crash recovery, Codex failure, reporting failure.

## Implementation gate
1. Review design and agree precise retry authorization, fixture and trusted test runner.
2. Implement isolated v0.6 scripts and deterministic local component tests on a dedicated branch.
3. Review code and Windows evidence; then explicitly authorize one controlled end-to-end pilot.
4. Independently inspect issue report and draft PR; close pilot without merge.
5. Update handover with evidence only after verification.

No change to WP-01/WP-02 status. No claims of Windows verification until observed.
