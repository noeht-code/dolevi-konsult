# C5.3 regression checkpoint

Candidate code: 32a5bc1ab294a253c0e59d0a61bc4c00b0d840ae. Last execution-verified revision: 1292529b88e8a11bb5507dc70be6b0853c069810.

Planned: 28 suites, 500 functional assertions, 74 PowerShell syntax checks. Counts are estimates until the actual transcript is reviewed.

Use a fresh detached LF worktree at the exact candidate revision. Run Test-BridgeC51.ps1 with ExpectedRevision equal to the candidate and CodexVersion 0.172.0. Preserve the complete transcript, including failures. Do not repair or retry silently.

Acceptance: every syntax check and suite passes; read-only host environment, account and remote base checks pass; no pilot gates enabled. Synthetic bootstrap and GitHub doubles do not establish actual independent installation or live publication success.

Product owner decision: retain hardcoded environment bindings unless a concrete defect or security risk requires changes. See V060_ENVIRONMENT_PORTABILITY.md.

Outstanding after regression: independently authenticated installation and actual bootstrap readiness, review of remaining trust limitations, explicit approval before disposable end-to-end pilot. No merge or release authorization.
