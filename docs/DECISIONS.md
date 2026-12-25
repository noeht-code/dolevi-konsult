# Decision log

| ID | Decision | State |
|---|---|---|
| DEC-001 | Offline-first single-device PWA, GitHub Pages; external accounting | Established |
| DEC-002 | Historical prices and invoice snapshots immutable | Approved |
| DEC-003 | Project-level hourly pricing; manual retrospective entry plus clock | Established |
| DEC-004 | No import of old invoices; continue numbering at production transition | Approved |
| DEC-005 | JSON backup replaces data, explicit confirmation; no automatic sync | Established |
| DEC-006 | Five tabs; Articles under Company; compact expandable filters | Approved |
| DEC-007 | Time defaults all dates/unbilled/all types; Reports all customers/projects/unbilled | Approved |
| DEC-008 | 1.9.7 accepted as design baseline; stop unrelated UI changes | Approved |
| DEC-009 | Full/partial credits, shared numbering, optional return on full credit, separate refunds | Approved |
| DEC-010 | TimeTracker name and exact selected clock icon for next release; current internal name retained until deliberate change | Approved |
| DEC-011 | GitHub documentation handover; distinguish evidence from plans | Approved direction |
| DEC-012 | Integer öre and explicit credit line allocation, migration strategy | Proposed engineering approach |

No approval of production use. New decisions must record rationale, affected requirements and tests. Do not treat proposed schema as final.

## WP-03 provisional test decisions for CR-001 through CR-012

- T07–T10 use positive net öre per original registration. Round cumulative VAT with WP-02 and subtract VAT already credited. Cap VAT at historical VAT and clear the exact remainder on full credit. This avoids drift on repeated small credits. For unversioned snapshots retain WP-01 gross and 25%, assigning any net rounding difference from the last row backwards without negative lines. Missing historical parties, identifiers, document or usable net prevent credit. Confirm legacy exceptions and mixed-rate policy before release.
- T09 releases the original registration IDs once on explicit full return. Edit prices in Tid before making another report draft. Keeping closed is final. Confirm whether later reversals should be supported.
- T10 and T13 use the configured next positive test number above earlier numeric documents, including zero-padded equivalents. Cancel or leave the form to discard a draft. Number gaps, series exhaustion, multi-device allocation and recovery across restored backups need production policy.
- T11 and T12 limit refunds to current refund due. Payment undo is hidden after credit to preserve history. Refund corrections, date ordering, audit controls and permanent PDF retention remain open. No real money moves.

## Development cost constraint
Use free services and standard GitHub-hosted runners for automated testing. Any additional cost requires explicit project owner approval. Codex CLI integration is the selected first automation pilot; authentication, usage limits and end-to-end integration remain to be verified.

## WP-02 engineering choices for the test build
For historical prices and VAT (CR-005), use hundredths of quantity and integer öre per unit. Multiply with BigInt and round half up per registration. Grouped lines sum those rounded amounts so report selection and attachment totals reconcile even when grouped quantity times price would differ. Round VAT half up once on document net. Add it to net for gross. A zero balance is settled even without payments.

Limit quantity to 10 million per row and price, line net and total net across stored registrations to SEK 10 billion each. This conservative aggregate cap keeps any report subset and percentage calculation safe in integer arithmetic. Gross and payments can reach SEK 12.5 billion. Missing or null optional defaults remain unset. These are engineering limits, not business policy.

New drafts capture one illustrative rate (0, 6, 12 or 25 percent). Old drafts without a rate use 25 percent. Unmarked issued snapshots retain WP-01's floating product sum and single gross rounding at 25 percent because the old preference did not affect invoices. No rewrite on load. Missing historical rows cannot establish a debt. Mixed rates, partial credit allocation, older data outside input limits and legal treatment remain open. No legal compliance claim. See WP-02 in TEST_PLAN.md.

## 2026-12-25 · WP-05

Owner accepted WP-04 on iPhone, 25/25 (#52). The #55 screenshot observations guide a narrow correction to clipped credit dates and columns, crowded date and term controls, off-screen due dates, credit navigation and flat exported PDFs. Preserve the ordinary preview direction, immutable original and shared series. Refusals permit inspection only. Test reset is separate from recovery. WP-06 rehearses with test data before any approved clean cutover.
