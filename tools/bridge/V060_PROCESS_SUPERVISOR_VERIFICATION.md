# v0.6.0 Process Supervisor verification

Date: 2026-11-30.
Tested commit: a814f8200e65520a71184419cba321c609f78826.
Source: product owner supplied Windows PowerShell transcript.

Previous eight suites: 109/109 PASS. Process Supervisor: FAIL at first assertion, Normal exit. Remaining nine checks not reached. Root cause unknown; the assertion does not expose returned status or exception. Do not infer successful process launch or termination. B2 remains open; no real Codex execution authorized by this result.

Next: collect local diagnostic status and underlying exception using a temporary in-memory instrumented copy of the supervisor, then correct and rerun. No production changes or publication.
