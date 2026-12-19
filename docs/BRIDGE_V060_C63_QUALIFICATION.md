# C6.3 gated qualification candidate

Candidate: `5d53eae3bdc5628b2c62cdbc265046f2732784a0`. This document is outside the candidate revision; do not substitute branch HEAD. All three mutation gates remain closed.

1. Fetch explicit design ref and create fresh detached LF checkout. Use independently approved Git executable. Export tools/bridge as ZIP from the exact candidate.
2. Compare archive path set and raw Git blob IDs against GitHub tree; derive SHA256 manifest independently. Authenticate external launcher, generator and verifier. Do not execute candidate scripts before this comparison.
3. Run Test-BridgeC51.ps1 with exact ExpectedRevision and CodexVersion 0.172.0. Expected 28 suites and 514 functional assertions, including 21 bootstrap assertions. Counts are predictions, not evidence. Capture complete transcript outside checkout.
4. Run external bootstrap Readiness against independently authenticated manifest and launcher. Verify all host identities and remote base. Confirm three mutation entry points remain gated; do not initialize or publish.
5. Record observed results, discrepancies and hashes. Any failure blocks qualification. Gate removal requires a new revision, fresh regression and manifest; this gated candidate is not the final release.

Known limits: same-user/TOCTOU, direct internal invocation, synthetic dispatch does not verify actual mutation. No automatic merge or replay. No production release approval or remote pilot mutation in C6.3.
