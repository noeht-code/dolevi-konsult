# Project handover — 2026-12-22

Resume [WP-01 #33](https://github.com/noeht-code/dolevi-konsult/issues/33) on `develop/1.10.0`. The owner reported functional acceptance on the installed iPhone, including the authentic November restore on retest. Keep main and the test deployment unchanged.

## Before closing WP-01

1. Confirm the review base and five-document diff. Follow the [generic order workflow](DEVELOPMENT_WORKFLOW.md). The previous generation 5 receipt does not qualify the candidate on Windows.
2. Independently review the [acceptance evidence](WP01_MANUAL_ACCEPTANCE.md), especially the AC-02 retention gap, AC-11 comparison limits and synthetic-only AC-12 case. Keep backups private. Preserve a verified recovery copy before any further device restore or PWA removal.
3. Obtain owner approval and merge, then record the merge and actual Bridge receipt against #33. Close WP-01 only when these steps are complete.

After closure, start WP-02 with shared amount and VAT rules. Check fractional quantities, rounding and legacy VAT against the [requirements](REQUIREMENTS.md) and [test plan](TEST_PLAN.md). Preserve original issued values. The [status backlog](STATUS.md) tracks remaining work, including diagnostics for the initial file-read error.

## Local documentation checks

`git diff --check` passed. Inline `python -B -` assertions passed for the five-file scope, Markdown links and table structure, AC-01 through AC-12, evidence identifiers and closure language. External links were checked as text only. Node was unavailable on PATH. No runtime, browser, device or private-backup tests were rerun for this documentation change.
