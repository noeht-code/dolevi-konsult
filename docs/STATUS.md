# Status — 2026-12-25

## Release packaging 1.10.0 · TEST 1.10.0-test.1 · cache 1.10.0-1

On 2026-12-25 the owner confirmed WP-07/WP-07B on iPhone, 7/7. Existing data remained available, invoice sorting worked in Normal and Compact views, invoices and credits expanded inline, A4 PDFs and preview worked, export, Mail attachment and print preview worked, selective recovery restored a changed customer field while retaining newer invoices, and airplane mode worked. Detailed edge cases were not individually reported.

The owner also [confirmed the separate TimeTracker Test installation](https://github.com/noeht-code/dolevi-konsult/pull/68#issuecomment-8076029351) after PR #68 and successful Pages run 51844168306. This acceptance predates the final packaging change.

Header and JSON versions follow the build. Production issuance identifies invoices and credits by number. Keep protected external JSON backups and issued PDF originals for recovery and accounting. Production publication and activation remain separate owner decisions.

## WP-07 (1.10.0-wp07-rc.2, cache wp07-2)

Local synthetic testing only. Fakturor combines numbered documents, stores the view per app store and opens PDF bytes through local links. New PDFs share a closing totals and company block. Existing stored originals remain authoritative. Recovery compares local and backup history before replacement. Owners can restore individual customer contact and address fields or names of matching customers, projects and articles. Missing records can be added separately. Financial history and existing registrations remain unchanged. An unreadable store has a separate raw export and recovery screen. Unknown history requires external reconciliation. Production recovery leaves issuance inactive.

See the owner acceptance above. No production cutover.

## WP-06 RC2 (1.10.0-wp06-rc.2, cache wp06-2)

Issued originals open their stored PDF. Production payment corrections append a dated full reversal referencing the original payment. After a credit or refund, reconcile manually pending a policy decision. No bank action occurs. TEST reset also stops its clock. At 80% of 4,500,000 stored JSON characters, export a separate backup and plan migration. Device quota can run out sooner. Keep the separate TEST rehearsal, reconciliation and cutover gates in the runbook.

Local packaging and synthetic verification only. No change to Pages, main, installed identities or owner data. Both installed-iPhone acceptance and written owner release approval are outstanding. Production remains unpublished. See [handover](HANDOVER.md#wp-06-operator-runbook). Prior status follows.

**WP-05 candidate 1.10.0-wp05-test.1** on integrated WP-04. The owner accepted 25/25 practical installed-iPhone checks for WP-04 on 2026-12-25 (#52). Issue #55 preserves planning and screenshot observations. WP-05 still needs review, delivery and [device checks](TEST_PLAN.md).

The approved design baseline is 1.9.7 (`eda7c197d8cd522d1b0730b80add0909b4035551`). Development targets 1.10.0 on `develop/1.10.0`. The current build is test-only. This order leaves main and the test deployment unchanged. No production release is approved.

## Historical invoices

Issued invoices use archived rows and customer details for historical reads. Drafts remain live. Missing rows make historical amounts unavailable, so the app preserves existing payments and blocks new ones because it cannot verify the payment ceiling.

The [acceptance record](WP01_MANUAL_ACCEPTANCE.md) covers the installed iPhone and successful authentic restore retest. Initial upgrade retention, exhaustive device comparison and invoice sequence were not separately reported. Missing-row behavior has synthetic coverage only. Earlier [Actions 45686910532](https://github.com/noeht-code/dolevi-konsult/actions/runs/45686910532) passed history, Chromium PDF, restore and overpayment checks on `26e4c33c09d88ed8607a5739a58bbbbe3860085c`.

## Remaining work

- Confirm [credit policies](DECISIONS.md) and test PDF sharing and offline restart on iPhone.
- Verify file-read diagnostics, archive actions and large amounts on the installed device. CI wiring remains separate.
- The approved [icon](../assets/approved-icon.webp), permanent archival, Swedish compliance, production numbering, recovery and clean initialization remain open.
