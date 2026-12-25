# Test plan

## WP-07 1.10.0-wp07-rc.2 (cache wp07-2) installed iPhone acceptance

On 2026-12-25 the owner confirmed WP-07/WP-07B on iPhone, 7/7. Existing data remained available, invoice sorting worked in Normal and Compact views, invoices and credits expanded inline, A4 PDFs and preview worked, export, Mail attachment and print preview worked, selective recovery restored a changed customer field while retaining newer invoices, and airplane mode worked. Detailed edge cases were not individually reported.

The owner also [confirmed the separate TimeTracker Test installation](https://github.com/noeht-code/dolevi-konsult/pull/68#issuecomment-8076029351) after PR #68 and successful Pages run 51844168306. This acceptance predates the final packaging change.

## Final owner checklist

- [ ] Protect external JSON backups and issued PDF originals. Rehearse JSON restore in the matching environment using synthetic data.
- [ ] Decide separately whether to publish production. Verify the installed identity, version, offline launch and empty inactive first start with no TEST data.
- [ ] Use existing Företag settings to verify company, VAT, seat, F-tax and payment details. Reconcile the first/next invoice number against all prior documents in Appkonfiguration. Stop on any discrepancy.
- [ ] Decide independently whether to activate. Preserve originals and updated protected backups after issuance and changes.

## Detailed regression scenarios for retesting

Use synthetic TEST data only. Record iOS version, installed identity, cache revision and results. Keep external copies before testing recovery.

- [ ] Relaunch offline. Switch Normal vy / Kompakt vy, restart and verify persistence. Check long names, large signed amounts and touch targets in portrait. Sort and filter mixed numbers 99–111. Expand and collapse in place, record a test payment and credit, follow both links and verify the original PDF stays identical.
- [ ] Open draft, original and credit PDFs. Inspect all pages, Swedish characters, references, negative credits, bottom totals, payment and company details, repeated headings and trailing attachments. Verify TEST and draft labels.
- [ ] Share once to Files for each PDF and JSON. Count files and check extensions, contents and absence of extra text. Cancel and verify no download. Check Mail attachment without sending and native Print preview.
- [ ] Compare a backup preceding 111. Verify replacement is blocked, preview and cancel additions, then add a missing customer and project. Restore only the existing customer name. Reload and verify the current address, registrations, invoice 111, credits, refunds, payments, PDF bytes and next number. Check that crossing 80% during inline payment displays the warning with the row still expanded. Use isolated synthetic browser fixtures for unreadable storage, failed writes, fresh restore and production activation gates. Never reset a live installation.

## WP-06 release gates

- [ ] Use installed Node and Playwright. In PowerShell set `$env:CHROME_LOG_FILE=Join-Path $env:TEMP 'wp06-chrome.log'` and run `Get-ChildItem tests/*.test.cjs | ForEach-Object { node $_.FullName; if ($LASTEXITCODE) { throw $_.Name } }`. WP-06 uses synthetic isolated browser storage and loopback only. Check git diff --check and status.
- [ ] On installed iPhone follow the [runbook](HANDOVER.md#wp-06-operator-runbook). Record OS, build, install names, worker updates, retained counts, airplane-mode launches, narrow-screen controls, Swedish glyphs, long multipage attachments and readable totals. Verify distinct test markings on all pages.
- [ ] Compare Files originals byte-for-byte before and after reload, changing live records and restoring a protected synthetic copy. Check ordinary and partial/full credit tax and references, balances, refund and sequence. Verify stale/corrupt copies and wrong environments fail without mutation. Confirm independent archive, capacity and recovery procedure. No reset of retained data.
- [ ] Owner and technical lead must verify exact domestic consulting scope in SEK at 25%, dates, registration, F-tax, invoice and credit content against the supplied [Skatteverket basis](https://www.skatteverket.se/foretag/moms/saljavarorochtjanster/momslagensregleromfakturering.4.58d555751259e4d66168000403.html) and retention duration, accessibility, protection and migration against [BFN chapter 7](https://www.bfn.se/wp-content/uploads/vl13-2-bokforing.pdf). No automatic legal certification. Exemption, reverse charge, foreign trade and mixed rates are outside scope.
- [ ] Obtain explicit publication and cutover decisions. Verify separate clean inactive install, external previous and first unused numbers, then independent activation approval. No live issuance during acceptance.

All tests below are planned unless evidence is explicitly recorded. Use synthetic data only. Record version/commit, environment, inputs, expected/actual result and PASS/FAIL. Preserve a pre-upgrade backup outside GitHub.

| ID | Coverage | Expected result |
|---|---|---|
| T01 | Upgrade 1.9.7, offline restart | Correct version; existing data retained |
| T02 | Customer/project/article edits and archive | Historical entry values and invoices unchanged |
| T03 | Time defaults, month/year boundary, 31+ rows, draft marker | Correct filter before pagination, locks intact |
| T04 | iPhone date, clock, decimal keypad, report panel | No overlap; correct values and explicit Klar |
| T05 | Report selection, CSV, draft create/delete | Correct totals; reservations released on deletion |
| T06 | Archive ordinary invoice | Unique next number; immutable snapshot |
| T07 | CR-001/002/005/006 | Compare original HTML, snapshot, PDF content and register before/after credit, repricing and rebilling | 
| T08 | CR-003/004 | Multiple partial credits, exact limit accepted, excess rejected per line and total |
| T09 | CR-006 | Full credit with return and without return; return only once; new invoice has independent history |
| T10 | CR-007/011 | Draft cancellation consumes no number; archived credit has own number, original reference, reason, correct negative totals |
| T11 | CR-010/012 | Settlement cases below, refund separate; draft has no financial effect |
| T12 | CR-008/009 | Restore old 1.8.4 and 1.9.7 backups; round-trip new credits/refunds/return history |
| T13 | Invalid backup / stale draft / storage failure | Reject invalid state, no partial archive or duplicate number |
| T14 | ICON-01 | Exact approved artwork at required sizes; verify iPhone icon, PWA identity and offline cache |
| T15 | PDF and archive | Credit and original readable, correct numbers, parties, VAT, references, attachments; no live-data drift |

T07 expected: original archived document and historical values remain identical; only derived settlement information changes.

## Settlement fixtures (SEK, gross original 100,000)
| Payments | Credits | Refunds | Expected balance |
|---:|---:|---:|---:|
| 0 | 100000 | 0 | 0 |
| 0 | 20000 | 0 | 80000 |
| 40000 | 20000 | 0 | 40000 |
| 40000 | 100000 | 0 | -40000 |
| 100000 | 20000 | 0 | -20000 |
| 100000 | 100000 | 0 | -100000 |
| 100000 | 100000 | 100000 | 0 |

Add fractional quantity, rounding, multiple VAT rates if supported, repeated credits, refund limits and malformed references. Automated domain tests plus manual installed-iPhone acceptance required. Production requires separate legal, archival, numbering and recovery verification.

## WP-03 local results, 2026-12-22

Windows PowerShell, installed Node and Playwright Chromium, build 1.10.0-wp03-test.1. Synthetic fixtures only. The WP-03 suite checks T07–T13 including all seven signed balances above, repeated partial credits down to one öre, legacy VAT rounding, excess amounts, locked versus released entries, repricing, rebilling and unchanged original PDF bytes. It also checks canceled review, failed storage, stale data, numbering, credit PDF text, invalid backups and file restore. WP-01 browser tests exercise legacy file restore including missing snapshots. No private backup, installed iPhone, simultaneous writer stress test or live service was used.

~~~powershell
$env:NODE_PATH="$env:LOCALAPPDATA\DoleviBridge\test-tools\node_modules;$env:NODE_PATH"
$node="$env:ProgramFiles\nodejs\node.exe"
& $node tests/wp01-backup-validation.test.cjs # exit 0
& $node tests/wp01-browser.test.cjs           # exit 0
& $node tests/wp01-history.test.cjs           # exit 0
& $node tests/wp02-calculations.test.cjs      # exit 0
& $node tests/wp03-credit.test.cjs            # exit 0
~~~

## WP-02 local results, 2026-12-22
After the archive correction, all four commands below passed again. Chromium rejected deleted, null, blank, non-string and incomplete versioned archive HTML before confirmation, with unchanged memory and local storage. An unversioned record without HTML still passed validation. Restore inspects the frozen document in an inert template because PDF export depends on its structure. This cannot authenticate the contents.

Test build 1.10.0-wp02-test.1. Windows PowerShell used the installed executable and process-local module path. Node v22.24.0, Playwright 1.55.1, Chromium 140.0.7339.186. Synthetic data only.

~~~powershell
$env:NODE_PATH="$env:LOCALAPPDATA\DoleviBridge\test-tools\node_modules;$env:NODE_PATH"
$node="$env:ProgramFiles\nodejs\node.exe"
& $node tests/wp01-history.test.cjs             # exit 0
& $node tests/wp01-backup-validation.test.cjs   # exit 0
& $node tests/wp01-browser.test.cjs             # exit 0
& $node tests/wp02-calculations.test.cjs        # exit 0
~~~

History and backup suites passed frozen reads, payment limits and missing-history checks. Real Chromium passed file restore and historical PDF byte equality after restore and live edits. The WP-02 Chromium suite passed fractional boundaries, 200 + 50 = 250 SEK and payment reduction, report/draft/PDF agreement, frozen rates, missing evidence and substituted zero VAT rejection, line and aggregate rejection on create/edit, malformed draft membership, zero settlement without payment controls and invalid defaults before mutation. The two half-öre rows give 0.03 SEK gross versus legacy 0.01 SEK. Independent review and installed iPhone tests remain outstanding.

## WP-05 installed iPhone checklist

WP-04 accepted 25/25 by the owner on 2026-12-25 (#52). Repeat the focused checks below on WP-05. At enlarged text verify the date controls, long labels, credit metadata, article amounts, separate actions and bottom safe area. Use gross 100 000 kr, payment 40 000, credits 20 000 and 80 000, refund 40 000. Verify balances 60 000, 40 000, −40 000 and zero, both linked PDFs and unchanged original. On disposable synthetic storage only, inspect rejected history, cancel reset, then confirm empty restart and verify external files.

Run all tests/*.test.cjs with the installed Node executable and Playwright module path above. WP-04 and WP-05 use synthetic data in routed Chromium, without a service worker or real share sheet.

1. Back up first. Upgrade the existing installation in place. Check build, retained records, offline relaunch and unchanged home-screen identity.
2. T06. Preview, save and cancel a draft. Verify no number consumed. Archive once, check row locks, large amounts at narrow width and exactly one increment. Reject reuse with leading zeros.
3. T15. Share ordinary and partial credit PDFs to Files. Compare parties, references, dates, signed lines, VAT, totals, payment details and attachment pages. Change live data, restart offline and reopen both documents from the register. Compare against saved files.
4. T13. In disposable test data verify JSON round trip, cancel, unreadable file, malformed file and older copy missing a credit. Confirm unchanged records after rejection. Simulate failed storage in Chromium. Reconcile against a separate register before proceeding after recovery.
5. Record device, iOS, build and results. Stop on mismatch. Apply the separate release gates in HANDOVER.md.

## WP-06 RC2 regression evidence

Run all eight WP-01–06 scripts using the installed tools above. The generated-build suite checks opened originals, credits, drafts, settlement labels, confirmed and cancelled correction, immutable PDF bytes, restore and rollback, clock isolation and capacity limits. Repeat on installed iPhone with synthetic TEST data before release approval.
