# v0.6.0 Process Supervisor verification

Date: 2026-11-30.
Tested commit: a814f8200e65520a71184419cba321c609f78826.
Source: product owner supplied Windows PowerShell transcript.

Previous eight suites: 109/109 PASS. Process Supervisor: FAIL at first assertion, Normal exit. Remaining nine checks not reached. Root cause unknown; the assertion does not expose returned status or exception. Do not infer successful process launch or termination. B2 remains open; no real Codex execution authorized by this result.

Next: collect local diagnostic status and underlying exception using a temporary in-memory instrumented copy of the supervisor, then correct and rerun. No production changes or publication.

## Diagnostic and corrected component retest

Product owner diagnostic transcript: Windows PowerShell 5.1.19041.6456, IOException 'The pipe has been ended' during asynchronous stdin write GetResult. The original implementation wrote an empty line even when no input was needed. Correction conditionally redirects and writes stdin only for nonempty input; required input failures remain errors.

Tested corrected commit: fef6b2a3220af502676f97f0faa44d9340af9e53. All 11 supervisor checks and final PASS marker observed in product owner transcript: normal exit, separate stdout, separate stderr, input delivery, nonzero exit, start failure, timeout, tree kill reported, bounded timeout handling, concurrent stream drain, immediate exit without input.

Earlier 109 checks passed at a814f82; they were not rerun at fef6b2a. Full 120-check regression remains pending. Tree kill reported does not establish descendant containment: timeout test used a single sleeping PowerShell process. Output memory cap, detached descendants, crash recovery, Codex integration and actual CLI execution remain unverified. No production authorization inferred.
