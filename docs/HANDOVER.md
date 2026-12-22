# Project handover — 2026-12-22

Resume [WP-01 #33](https://github.com/noeht-code/dolevi-konsult/issues/33) on `develop/1.10.0`. The owner reported functional acceptance on the installed iPhone, including the authentic November restore on retest. Keep main and the test deployment unchanged.

## Before closing WP-01

1. Confirm the review base and five-document diff. Follow the [generic order workflow](DEVELOPMENT_WORKFLOW.md). The previous generation 5 receipt does not qualify the candidate on Windows.
2. Independently review the [acceptance evidence](WP01_MANUAL_ACCEPTANCE.md), especially the AC-02 retention gap, AC-11 comparison limits and synthetic-only AC-12 case. Keep backups private. Preserve a verified recovery copy before any further device restore or PWA removal.
3. Obtain owner approval and merge, then record the merge and actual Bridge receipt against #33. Close WP-01 only when these steps are complete.

After closure, start WP-02 with shared amount and VAT rules. Check fractional quantities, rounding and legacy VAT against the [requirements](REQUIREMENTS.md) and [test plan](TEST_PLAN.md). Preserve original issued values. The [status backlog](STATUS.md) tracks remaining work, including diagnostics for the initial file-read error.

## Local documentation checks

`git diff --check` passed. Inline `python -B -` assertions passed for the five-file scope, Markdown links and table structure, AC-01 through AC-12, evidence identifiers and closure language. External links were checked as text only. Node was unavailable on PATH. No runtime, browser, device or private-backup tests were rerun for this documentation change.
## WP-04 recovery and release gates

Use one installed test PWA and one active window. Keep its origin, manifest, scope and storage key unchanged. After each archive, payment or refund save a dated JSON copy outside browser storage and retain earlier generations. Save each ordinary and credit PDF separately in protected storage. Verify the files open and record the highest number independently. JSON contains unencrypted personal data. Use trusted files only.

On recovery stop entry and numbering. Preserve the current JSON first. Compare the latest backup with the independent register, PDF copies and payments. Download cloud files locally before selecting them. Check the preview and cancel on any discrepancy. Replacement can lose edits and drafts. Reconcile again after reopening offline. If history is incomplete, a number is uncertain or a write cannot be verified, stop and escalate to the owner and technical lead. Never guess a restart number, clear storage to bypass rejection or issue from two copies.

Ordinary and credit archives share a positive numeric series. A single verified localStorage replacement commits the document, row locks or releases and next number together. A stale revision blocks writes. This provides no concurrent-writer lock, disaster recovery, tamper proofing or guarantee against device loss or eviction. Restore compares known documents, settlements and sequence against local state. With erased storage even an old file may look current. Confirmation requires independent reconciliation. Missing legacy evidence cannot be reconstructed. PDFs are regenerated from frozen content using WinAnsi. Unsupported characters may appear as question marks and future renderer changes can change bytes.

Before any production cutover obtain separate technical sign-off, current Swedish compliance review and explicit owner approval. Agree on retention, secure backups, recovery drills and numbering policy. Freeze the old issuer and reconcile its last number and outstanding balances. Record the owner-approved first unused number N in writing (for example 125 only if 124 is verified last and the approved series continues). Preserve test backups separately. Use a separately approved clean initialization with verified company, customers and opening records, no demo transactions or test counters. Verify N and the empty production archive before authorizing first use. This build performs no cutover.
