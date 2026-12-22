# Status — 2026-12-22

**WP-01 functional acceptance reported. Formal closure pending.** For [#33](https://github.com/noeht-code/dolevi-konsult/issues/33), obtain independent technical review, owner approval and merge of this documentation, then record the Bridge receipt. Only after closure may WP-02 begin.

The approved design baseline is 1.9.7 (`eda7c197d8cd522d1b0730b80add0909b4035551`). Development targets 1.10.0 on `develop/1.10.0`. Build `1.10.0-wp01-test.1` is test-only. This order leaves main and the test deployment unchanged. No production release is approved.

## Historical invoices

Issued invoices use archived rows and customer details for historical reads. Drafts remain live. Missing rows make historical amounts unavailable, so the app preserves existing payments and blocks new ones because it cannot verify the payment ceiling.

The [acceptance record](WP01_MANUAL_ACCEPTANCE.md) covers the installed iPhone and successful authentic restore retest. Initial upgrade retention, exhaustive device comparison and invoice sequence were not separately reported. Missing-row behavior has synthetic coverage only. Earlier [Actions 45686910532](https://github.com/noeht-code/dolevi-konsult/actions/runs/45686910532) passed history, Chromium PDF, restore and overpayment checks on `26e4c33c09d88ed8607a5739a58bbbbe3860085c`.

## Remaining work

- WP-02 has not started. Unify amount and VAT calculations and resolve rounding and legacy VAT before credit work. See the [package sequence](CODE_REVIEW.md) and [test plan](TEST_PLAN.md).
- Backlog includes CI test wiring, file-read diagnostics, clearer archive actions, amount wrapping and workflow cleanup.
- Credits, returns, refunds, persistence safety, PDF changes and the approved [icon](../assets/approved-icon.webp) remain ahead. Keep PDF preview, permanent archival, Swedish compliance, production numbering, recovery and clean initialization open for separate decisions.
