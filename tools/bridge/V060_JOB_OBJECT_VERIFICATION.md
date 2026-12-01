# v0.6.0 Job Object verification

Date: 2026-12-01.
Tested commit: a2352162c085821e73926c2a82abebcb93135bab.
Source: product owner supplied Windows PowerShell console transcript.

All eight isolated Job Object checks passed, including final JOB OBJECT TESTS PASS marker: normal contained exit, contained wait timeout, close kills running parent, child started inside job, close kills parent and child, crash fixture running, supervisor forcibly terminated, supervisor death kills job processes.

The fixture confirms termination of the tracked parent and child after explicit job closure and forced termination of the job owner. It does not establish containment of arbitrary external or broker-created processes, behavior during the pre-assignment suspended launch window, or compatibility with Codex sandbox. No redirected streams or integration with Process Supervisor yet. Earlier 132 checks passed at ec45a0a; combined 140-check regression pending. No actual Codex execution or publication. B2 remains open for integration and verification; B3 and C outstanding. v0.5 and application unchanged.
