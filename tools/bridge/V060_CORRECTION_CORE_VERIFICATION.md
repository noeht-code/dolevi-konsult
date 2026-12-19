# v0.6.0 Stage B2 correction core verification

Date: 2026-11-30.
Tested commit: 0341555fcbbfe716cbc2c60987b19a00afcecab7.
Source: product owner supplied Windows PowerShell console transcript.

Observed 109/109 individual PASS lines and eight final PASS markers: 23 decision, 11 state, 9 inspection, 14 observed evidence, 12 local approval, 12 simulated loop, 15 Codex adapter, 13 correction core checks.

Correction core: ten scenarios passed (Pass, Correct, Deny, Repeat, Scope, Protocol, CorrectionProtocol, ChangedTask, Dirty, ChangedEvidence). Three additional checks confirmed the consumption marker existed before the correction execution callback in Correct, Repeat and CorrectionProtocol. Dirty workspace rejected before execution. Component verification only: callbacks simulated execution, approval and remote identity refresh.

B2 remains open for timeout and process lifecycle handling. Actual Codex, interactive approval, remote identity retrieval, trusted caller authorization, exclusive worker lock, workspace/state provenance, crash recovery and publication gate are not verified by these tests. No production authorization or end-to-end AUT-0601..0608 pass inferred. B3 and C remain outstanding. v0.5 and WP status unchanged.
