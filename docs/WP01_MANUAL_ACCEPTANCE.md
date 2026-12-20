# WP-01 manual acceptance checklist

Status: PENDING. Work package #33. Automated and browser smoke evidence is not installed-iPhone acceptance.

## Preparation

- Record UTC date, tested Git commit, displayed build, deployment URL/source, iPhone model and iOS version. Confirm the installed PWA runs the intended build; stop if uncertain.
- Use only isolated synthetic test data. Save and verify a local pre-test backup in Files. Never upload backups or invoices to GitHub.
- Owner runs installed-iPhone scenarios; technical lead first exercises the same flows in a browser where possible. Record each environment separately.

## Installed iPhone PWA scenarios

| ID | Action | Expected |
| --- | --- | --- |
| AC-01 | Export current data before changes | Backup exists and is readable |
| AC-02 | Open intended test build | Correct build, existing data retained |
| AC-03 | Register 2 h at SEK 100, create draft and archive with unique test number | Net 200, illustrative VAT 50, gross 250; original snapshot and number |
| AC-04 | Change live customer name, project reference and future price; reopen original | Original customer, period, lines, price, totals and reference remain unchanged |
| AC-05 | Try to edit/delete the issued source registration in UI | Registration remains locked |
| AC-06 | Register 50 then 200 in payments | Partial: remaining 200; paid: remaining 0; original invoice unchanged |
| AC-07 | Save/read original PDF before and after changes | Historical document content unchanged |
| AC-08 | Close and reopen installed PWA offline | Same invoice and both payments accessible |
| AC-09 | Export new backup, create a distinguishable synthetic change, restore backup after confirmation | Original entries, snapshot, PDF, payments and sequence match export |
| AC-10 | Cancel restore and attempt a malformed synthetic backup | Existing data unchanged |

The source-entry mutation test is an isolated automated fixture, not an instruction to bypass UI locks.

## Authentic legacy export

AC-11: Preserve the unchanged older export locally. Restore a copy, compare counts, records, invoice details and existing payments against the original. Record source version. If unavailable, keep acceptance pending; do not substitute a hand-edited fixture.

AC-12: If historical rows are absent, represent amounts as unavailable, preserve existing payment events and prohibit new payments. Compare the export before and after restore. A synthetic negative fixture supplements, not replaces, authentic compatibility evidence.

## Evidence and gate

For every scenario record inputs, expected/actual, PASS/FAIL, environment and private evidence reference. Correct active-scope failures and rerun affected tests. Do not start WP-02 until all WP-01 gates and owner approval are recorded.
