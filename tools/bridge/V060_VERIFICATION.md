# v0.6.0 verification ledger

## Component verification — 2026-11-30

Status: PASS, component scope only.
Source: product owner supplied Windows PowerShell console transcript.
Tested commit: c5cbf1ed7eadf33a13bddfba5b83d928570f72f2.
Command: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\bridge\Test-BridgeCorrectionChecks.ps1`.
Observed: 23 individual PASS lines, followed by `CORRECTION COMPONENT TESTS PASS`.

Covered: initial fixture failure, correction failure, attempt limit, security/scope/base/approval failures, operational/unknown failures, publication-check prerequisite, valid/missing approval, invalid attempt/issue/decision/consumed/evidence digest/scope/expiry, changed task and stale base.

Initial fetch did not retrieve the dedicated branch; explicit refspec fetch succeeded and detached worktree was created at the tested commit. No application edits or Codex execution reported.

Not verified: trusted evidence generation, approval provenance, atomic consumption, actual correction execution, independent workspace checks, publication, cleanup, crash recovery or end-to-end AUT-0601..0608. Existing v0.5 baseline and WP status remain unchanged. No pilot authorization inferred.
