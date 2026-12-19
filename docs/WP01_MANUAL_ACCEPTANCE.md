# WP-01 manual acceptance checklist

Status: pending. Automated regression is not installed-iPhone acceptance.

## Installed iPhone PWA

- Record the tested version, commit, date, and device/iOS version.
- Use isolated synthetic data. Export a backup before the test.
- Archive an invoice, edit its customer and source entries, then reopen the invoice and verify the original customer, period, and amounts.
- Register a partial payment and then the remaining amount; verify the historical amounts, outstanding balance, and paid status.
- Restart the installed PWA offline and verify the same archived invoice and payments.

## Authentic legacy backup

- Keep the original export local and unchanged; use a copy in an isolated test installation.
- Restore a representative legacy export and compare historical invoices, payments, and entries with the original.
- Verify missing historical snapshots are reported as unavailable and cannot receive new payments.
- Export and restore a new backup; compare the resulting history.

## Decision

Record expected and actual results and PASS/FAIL for each check; retain evidence privately.
Do not place customer data or backups in GitHub. Do not start WP-02 or release to production until the remaining WP-01 acceptance is explicitly approved.
