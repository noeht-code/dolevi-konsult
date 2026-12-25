# Architecture

## Observed baseline (1.9.7 release ZIP)
Single HTML/CSS/JavaScript application (`index.html`), static GitHub Pages hosting, `manifest.webmanifest`, `sw.js`, PNG icons. No backend or authentication. Service worker caches application shell, network-first navigation with offline fallback; cache `dolevi-shell-v1.9.7`. Manifest currently says Dolevi Konsult / Dolevi, Swedish, standalone. Local data key `dolevi-demo-v01`; separate clock key `dolevi-clock-start`. Preserve origin and keys for upgrades.

| Object | Relationship / observed fields |
|---|---|
| customers | numeric id, customer details |
| projects | id, customerId, project details and price |
| articles | id, article defaults |
| entries | id, projectId, articleId, date, quantity, price, comment; draftId or invoiceId |
| invoices | id, customerId, entryIds, status, dates; invoiceNumber, archiveHtml, archiveSnapshot, payments |
| archiveSnapshot | company, customer, entries, projects, invoice metadata |
| payments | id, date, amount, note |
| company / appConfig / invoiceSequence | company metadata, preferences, next number and legacy sequence |

Backup envelope `format: dolevi-demo-backup`, version and data. Restore validates arrays, IDs, project/customer relation and payment constraints, replaces state with confirmation. Validation is not comprehensive; do not assume all references are checked. Backups are plaintext.

## Historical findings before WP-01 and WP-02
- `invoiceItems(i)` reads live entries by entryIds; `invoiceRegisterCard(i)` uses those entries and live customer data. This is unsafe once entries are returned or repriced.
- `receivableTotal(i)` prefers archiveSnapshot.entries but falls back to live entries and hardcodes 25% VAT. Restore payment validation also uses 25%. Credit calculations must not blindly reuse this logic.
- `archiveTestInvoice(i)` freezes HTML and snapshots, assigns number from appConfig.nextInvoiceNumber and locks entries. Numbering is local only; older restore can roll it back.
- PDF is generated on demand, not a permanently archived PDF. Review all historical read paths including PDF, reports, list, payment panel and backup validation.

## WP-02 test candidate
The inline calculate function produces version 1 lines keyed by entryId and document netOre, vatOre, grossOre and vatRate. Reports, CSV and preview use the same line amounts. Drafts reserve unique live entries and store the selected rate. Issue copies calculationVersion and vatRate onto the invoice and freezes amounts alongside snapshot entries. PDF generation still reads archived HTML for issued content.

invoiceAmounts checks the recorded version, rate, unique row membership and every amount against snapshot rows before returning frozen evidence. Any remaining marker requires the full set. Restore checks even unpaid invoices before offering replacement. Payment sums and remaining balances use integer öre. Legacy missing history stays read-only. These checks detect inconsistencies, not coordinated rewriting or removal of all evidence. Plaintext backups have no authenticity protection.

## WP-03 local credit model
Optional top-level credits and refunds arrays appear together on the first ledger change. Credits are ordered by shared invoice number and link to originalId and originalNumber. Each stores the issue date, archive time, reason, positive net allocation in original snapshot order, signed amounts keyed by entry ID, frozen parties, selected historical entries and HTML. The register opens them under the original. PDF generation reads archived HTML. A final decision of return releases only rows still owned by that original. Closed leaves them locked. Rebilling uses a new invoice ID. Refunds have a separate ID, originalId, date and positive SEK amount validated in öre.

Credit drafts live in the open form only. Archive compares object identity and serialized state, builds a candidate copy and replays the ledger with the backup validator before one localStorage write. Replay compares the complete generated credit including frozen HTML, so future renderer changes need a compatible reader. Ordinary archive retains its in-memory rollback. Writes compare the last observed storage value and verify readback. A failed credit write leaves memory untouched. Restore requires a fresh preview if memory changes. These checks detect stale tabs but cannot serialize simultaneous writers, guarantee recovery after storage failure or authenticate backups. Use one tab and device.

Signed balance = original gross − archived credit gross (absolute) − payments + refunds. Positive is due, zero settled, negative refund due. Draft credits do not change balance. Credit and payment statuses are distinct dimensions.

## Deployment
Update version display and service worker cache together. For icon change deploy manifest and icons as well as index.html/sw.js. Keep PWA identity/scope stable. Back up before upgrade; verify version and offline restart on iPhone. No private data in repository or static assets.

## WP-05 archive contract

Unversioned documents retain the old HTML and flat PDF path, including legacy identifiers and encoding limits. New archives store pdfVersion 2 with frozen HTML and financial snapshots. Keep each version branch when adding formats. Credit replay checks financial facts separately, uses the frozen legacy HTML contract for old credits and checks v2 fields against snapshots. Unknown PDF versions fail closed. These checks do not authenticate files.

JSON stores document sources, not PDF bytes. V2 lays out A4 using local Arial measurements and Helvetica WinAnsi text. Other glyphs use local canvas image runs, which depend on installed fonts and lack searchable text. Devices may differ in wrapping, glyphs and bytes. Save and verify each PDF separately alongside dated JSON generations. Existing older builds may reject new credits. Durable original PDF retention, integrity verification and recovery across upgrades remain production gates.
