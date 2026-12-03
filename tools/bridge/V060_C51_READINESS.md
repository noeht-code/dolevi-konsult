# C5.1 readiness checkpoint

Prepared, not Windows verified. Run Test-BridgeC51.ps1 from clean detached design worktree. Expected 309 prior + 9 new functional checks, 16 suites, syntax preflight, then read-only host diagnostic. No Codex, no remote mutation, no permanent state initialization. Host diagnostic may reject legitimate Git configuration; report exact rejected key, never disable protections blindly. Both initialization and attended pilot remain explicitly disabled.

History checks exact normal/corrected sequences, receipt binding, workspace intent and absence after cleanup, orphan state and bounded journal. Tests cover normal history, active run, missing/unconfirmed receipt, orphan intent, wrong phase, environment override, restored history. Actual corrected history and host transport need further evidence. Host report now reads back comment independently; agent remote removed. Workspace intent persisted before clone.

Outstanding before enabling: review actual host diagnostic, trusted revision pin and executable provenance, environment/config isolation (current denylist incomplete; credential helper and URL rewrites may be legitimate), explicit initialization, safe cleanup and actual clone verification, denial classification, remote envelope strictness, report receipt identity retention, corrected history and restart pilots. Current diagnostic reads local config keys only, does not establish sandbox isolation. No production authorization. No app or v0.5 changes.

## First Windows regression — FAIL

At f7fb0ad, 54 syntax checks and first 14 suites passed. Worker suite passed first six scenarios and ReportFailure status/execution count, then failed ReportFailure push count. Preflight suite and host readiness not reached. Root cause unknown; intermittent behavior is a hypothesis, not established. Commit 163c18b adds synthetic scenario result/stage and callback counts before assertions. Run targeted Worker suite three times, stop on first failure, then full C5.1 if all pass. No security gate relaxed; initialization and pilot remain disabled.
