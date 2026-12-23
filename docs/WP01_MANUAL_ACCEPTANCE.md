# WP-01 acceptance evidence — 2026-12-22

The owner reported functional acceptance of immutable historical reads for [issue #33](https://github.com/noeht-code/dolevi-konsult/issues/33). [Formal closure](STATUS.md) remains open.

## Installed PWA

The owner tested **1.10.0-wp01-test.1** on an iPhone 17 Pro running iOS 27.0.1. The reported Pages commit was `f83269837e0514611d2859c68e0480650c2e288b`, with the same tree as the develop base. Results below reflect the owner's report. Amounts are in SEK.

| ID | Expected behavior | Device evidence |
|---|---|---|
| AC-01 | Save a pre-test backup | Pass. Exported to Files. |
| AC-02 | Show the intended build and retain existing data across upgrade | Version confirmed. Initial upgrade retention was not separately reported. |
| AC-03 | Archive a numbered draft for 2 h at 100/h, net 200, VAT 50, gross 250 | Pass. Owner archived the two hours at the test rate. |
| AC-04 | Preserve the issued snapshot after live edits | Pass. Changing customer, project and rate left the archived invoice unchanged. |
| AC-05 | Prevent edits or deletion of billed time | Pass. Billed row remained locked. |
| AC-06 | Reduce the outstanding balance to 200 and then zero | Pass. Registered 50 followed by 200. |
| AC-07 | Preserve the original PDF | Pass. Saved the PDF and rechecked it after changes and payments. |
| AC-08 | Keep history available offline | Pass. Reopened offline and saw the invoice and both payments. |
| AC-09 | Restore the current export over subsequent edits | Pass. Restoring the day's backup reverted the customer edit. |
| AC-10 | Leave data intact on cancellation or invalid input | Pass. Owner verified cancellation and rejection of an invalid backup. |
| AC-11 | Restore an authentic older export and recover current data afterward | Pass on retest. See restore sequence below. |
| AC-12 | Preserve payments but block new ones when historical rows are missing | Condition absent in the authentic backup. Synthetic coverage only. |

An initial screenshot showed an older-file read error. The cause remains unknown. On retest the authentic November **1.9.0** backup restored and the day's invoice disappeared. Restoring the latest backup from that day brought it back. The owner confirmed invoices and payments matched. An exhaustive on-device comparison and invoice sequence verification were not separately reported.

## Independent evidence

- AC-11 passed a deep-equality comparison using the exact base code for 3 customers, 4 projects, 10 entries, 4 invoices and 3 payments.
- AC-12 passed an independent synthetic negative test. Missing historical rows leave amounts unavailable and existing payments read-only. Source-row mutation belongs in isolated fixtures only.
- Browser and automated evidence is tracked in [#33](https://github.com/noeht-code/dolevi-konsult/issues/33), [PR #37](https://github.com/noeht-code/dolevi-konsult/pull/37) and [Actions 50685478611](https://github.com/noeht-code/dolevi-konsult/actions/runs/50685478611). [Pages 50687566892](https://github.com/noeht-code/dolevi-konsult/actions/runs/50687566892) records the test deployment.

Keep raw backups and invoices private. For retests, verify the installed build and a local recovery copy before replacing data. Record device observations separately from fixture results.
