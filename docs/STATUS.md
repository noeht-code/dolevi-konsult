# Status — 2026-12-22

**WP-04 candidate 1.10.0-wp04-test.1** Test only. See [device checks](TEST_PLAN.md) and [recovery and cutover](HANDOVER.md). Review, integration, owner delivery and installed-iPhone acceptance remain separate.

The approved design baseline is 1.9.7 (`eda7c197d8cd522d1b0730b80add0909b4035551`). Development targets 1.10.0 on `develop/1.10.0`. The current build is test-only. This order leaves main and the test deployment unchanged. No production release is approved.

## Historical invoices

Issued invoices use archived rows and customer details for historical reads. Drafts remain live. Missing rows make historical amounts unavailable, so the app preserves existing payments and blocks new ones because it cannot verify the payment ceiling.

The [acceptance record](WP01_MANUAL_ACCEPTANCE.md) covers the installed iPhone and successful authentic restore retest. Initial upgrade retention, exhaustive device comparison and invoice sequence were not separately reported. Missing-row behavior has synthetic coverage only. Earlier [Actions 45686910532](https://github.com/noeht-code/dolevi-konsult/actions/runs/45686910532) passed history, Chromium PDF, restore and overpayment checks on `26e4c33c09d88ed8607a5739a58bbbbe3860085c`.

## Remaining work

- Confirm [credit policies](DECISIONS.md) and test PDF sharing and offline restart on iPhone.
- Verify file-read diagnostics, archive actions and large amounts on the installed device. CI wiring remains separate.
- The approved [icon](../assets/approved-icon.webp), permanent archival, Swedish compliance, production numbering, recovery and clean initialization remain open.
