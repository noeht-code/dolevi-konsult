## Current Bridge release checkpoint — 2026-12-09
RC4 attended fixture edition qualified at f9a806b047c3d30437d71ed85b8f0373a07e3874. Real recovery and both end-to-end pilots PASS; PRs 19 and 20 independently verified, unmerged. Read tools/bridge/V060_RELEASE.md, V060_OPERATOR_MANUAL.md and V060_RC4_QUALIFICATION.md. No further code changes required for this bounded milestone. Standalone migration awaits owner confirmation of visibility and migration approach. Generic tasks and unattended v0.6 remain outstanding. Historical checkpoints below are superseded for Bridge status.

## Verified C5.3 regression — 2026-12-07
Exact tested revision 32a5bc1ab294a253c0e59d0a61bc4c00b0d840ae: 500/500 functional assertions, 28/28 suites, 74/74 syntax checks, full read-only host readiness including account PASS. See tools/bridge/V060_C53_VERIFICATION.md for evidence and limits. Next independent installation/bootstrap readiness; all three gates remain closed. No merge or release approval.

## C5.3 implementation checkpoint — 2026-12-07
Candidate code through 45c235911af3de3870afac45accf7f13aa7a1d7d: account checks, publication rechecks, structured report receipts, strict phase sequences including REPORT_CONFIRMED, standalone read-only bootstrap and associated tests. Planned 28 suites / 482 assertions / 74 syntax checks, not yet executed. Last verified code remains 1292529b88e8a11bb5507dc70be6b0853c069810. Read tools/bridge/V060_ENVIRONMENT_PORTABILITY.md for hardcoded bindings and migration rules. Remaining integration review includes host report mocks, worker journal expectations, actual independent bootstrap installation and full regression. All three gates remain closed; no merge or release approval.

## Verified C5.3 checkpoint — 2026-12-07
Verified code revision: 1292529b88e8a11bb5507dc70be6b0853c069810. User-supplied Windows transcript: 25 suites, 70 syntax checks, planned 436 functional assertions, FULL C5.1 COMPONENT REGRESSION PASS, HOST ENVIRONMENT PASS, HOST READINESS PASS (READ ONLY), FULL C5.1 READINESS PASS. Codex 0.172.0; remote base 263c8327413d9d92685521596e3c9d321b311b20. No unexpected failures. Next: independent bootstrap completion and C5.3.3 authentication, then publication, receipts and phase graph. No gate activation, merge or release approval. This documentation commit is not the tested revision.


## C5.3 regression checkpoint (2026-12-07)
Design branch bridge/v0.6.0-design, draft PR 15. Candidate code through 34e5965 includes raw blob, index, metadata hardlink and external manifest checks and issuance tests. Expected 25 suites / 436 assertions, not executed; last verified d3719d0 with 404 assertions. Run Test-BridgeC51.ps1 in a fresh LF detached worktree at the exact reviewed checkpoint revision, CodexVersion 0.172.0. All three pilot gates remain closed. Independent bootstrap installation, descendant containment, path alias policy, authentication, publication, receipts and phase graph remain open. No app changes or release approval.

# Design branch update — 2026-12-06

This section supersedes the historical v0.6 planning status below, on bridge/v0.6.0-design only. Draft PR 15 remains unmerged. Latest observed complete Windows readiness: d3719d0b06ed1fe5f4c32ee8426e3fc41e5530b9; 404 functional assertions, 23 suites, 66 syntax checks, 102 matching raw blobs. Use $HOME\Dolevi-Bridge-v060-LF. C5.3 raw blob check implemented at 9a9905d, not yet verified. All three gates remain closed. Read tools/bridge/BRIDGE_KNOWLEDGE_BASE.md, V060_C52_VERIFICATION.md and V060_C52_REVIEW.md before continuing. Remaining C5.3 security work and live pilot outstanding; no application or WP status change. Preserve historical evidence below.

# Project handover — 2026-11-25

## Current state
- Repository: noeht-code/dolevi-konsult; branch develop/1.10.0. Main unchanged by bridge pilots.
- TimeTracker baseline 1.9.7. WP-01 automated historical invoice tests passed (Actions run 45686910532); installed iPhone acceptance and authentic legacy backup outstanding. WP-02 must not start before WP-01 verification. No application code changed during bridge work.
- Development Bridge v0.5.0: all eight pilot acceptance criteria passed on Windows. Continuous worker stopped (console returned to prompt). PR 14 inspected and closed without merge; issue 13 closed. See tools/bridge/POLLING_PILOT.md and VERIFICATION_V042.md.
- Next proposed milestone v0.6.0: controlled correction loop, initially disposable fixtures only. Define bounded attempts, independent tests, scope validation, explicit authorization for retries, failure reporting, no automatic merge. Existing v0.5 does not authorize retry; do not silently change that rule. No implementation yet.
- New chat recommended now. Read this file, docs/DEVELOPMENT_WORKFLOW.md, tools/bridge/POLLING_PILOT.md and actual current scripts before editing. GitHub is source of truth; check current branch head.

## Evidence
- v0.4.2: issue 7 stale-base rejection, cleanup reported, duplicate blocked; concurrent claim test passed; issue 8 positive regression, PR 9 closed unmerged.
- v0.5: issue 10 positive Once pilot, PR 11 closed unmerged; issue 12 modified approval rejected before Codex and consumed; issue 13 continuous pickup and exclusive worker lock verified, PR 14 only bridge-pr-smoke.txt with DOLEVI BRIDGE PR TEST.
- Report: https://github.com/noeht-code/dolevi-konsult/issues/13#issuecomment-7176926836
- Cleanup is runner-reported. Long-duration unattended operation, comprehensive isolation and post-Codex failure paths remain unverified. Test branches retained.

## Environment and operating rules
- Windows local clone: $HOME\Dolevi-TimeTracker-Dev; Git, gh, Codex CLI authenticated using ChatGPT. Explicit windows.sandbox elevated for workspace-write. No additional paid services or paid API authorized; quota not independently verified.
- Start-DoleviBridge-v05.ps1 polls local approval queue every 30 seconds; Approve-BridgeTask.ps1 displays task and requires JA. Runner v042 re-fetches GitHub body and validates hash and base. Shared GitHub identity cannot establish human approval; local approval is required. Queue and claims persist under LOCALAPPDATA\DoleviBridge. Same-user software is not isolated by queue. Single PC/user; no automatic retry, merge, update or arbitrary app tasks. Older scripts must not be used to bypass controls.
- Public repository: no real customer data, secrets or backups. iPhone installed PWA only; local storage and backup/restore; no sync. Test data discarded before production.
- User product owner; assistant technical lead; Codex implementation/testing. Swedish conversation, English documentation; factual evidence, no inventions. User says Fortsätt to resume concrete work; stop for local execution or decisions. No background work between chat turns. Keep documentation current and warn when context reliability degrades.
