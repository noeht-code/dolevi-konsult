# v0.6.0 supervised adapter verification

Date: 2026-11-30.
Tested commit: ec45a0af0d551eafb90cd087537c7d8315c4dd3d.
Source: product owner supplied Windows PowerShell console transcript.

All nine suites and 132 individual checks passed on the same commit: 23 decision, 11 state, 9 inspection, 14 observed evidence, 12 local approval, 12 simulated loop, 25 adapter, 13 correction core, 13 supervisor. This closes the pending full regression after the optional stdin fix.

New adapter checks: case-insensitive initial phase, supervised protocol success, rejection of TIMEOUT, OUTPUT_TIMEOUT, OUTPUT_LIMIT, PROCESS_ERROR and NONZERO_EXIT despite valid protocol, unconfirmed termination, missing exit code and malformed output. Supervisor rejected oversized stdout and stderr independently. Default captured text limit is 1048576 characters per stream, not a total process memory limit.

Get-Command codex and codex.exe both resolved an Application at %LOCALAPPDATA%\\Programs\\OpenAI\\Codex\\bin\\codex.exe. Native executable discovery confirmed; actual invocation, argument parsing, CLI protocol and sandbox behavior not exercised.

Component regression only. No actual Codex execution or integrated real approval. Descendant containment, bridge crash handling, trusted runner authorization and workspace provenance, remote refresh and publication remain outstanding. B2 remains open for process containment. B3 and C remain outstanding. No production authorization or end-to-end AUT-0601..0608 pass inferred. v0.5 and WP status unchanged.
