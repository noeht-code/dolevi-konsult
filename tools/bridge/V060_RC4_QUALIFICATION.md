# RC4 qualification — 2026-12-08

Qualified implementation revision: `f9a806b047c3d30437d71ed85b8f0373a07e3874`.

Operator transcripts show 76 syntax checks, all 28 existing component suites (514 assertions), the separate first-pilot recovery component test, host readiness, and real recovery PASS. RC3 real workspace creation passed for both agent and publication. RC4 local manifest: 119 files, SHA256 `66944e7b6837e97879f798aff122ca1d827bb83a5568032bc03efa7c87f1a87d`. Manifest generated locally, not independently issued.

Issue 16 stopped before Codex because the clone configuration allowlist omitted remote.origin.tagopt. RC3 fixed this. RC4 archived the failed state, retained claims and installation identity, and restored readiness. Recovery is limited to a first run stopped before Codex; not general crash recovery.

## Real attended pilots

| Issue | Attempts | Draft PR | Head | Report |
|---|---:|---:|---|---|
| 18 | 1 | 19 | `269383f12bc69df4e13029b509ab5ae88dac2e14` | https://github.com/noeht-code/dolevi-konsult/issues/18#issuecomment-7532886595 |
| 17 | 2 | 20 | `59d009112f9f1097a739c59ce892212df4390bc8` | https://github.com/noeht-code/dolevi-konsult/issues/17#issuecomment-7532958458 |

Operator transcript confirms FULL RC4 PILOTS PASS, including separate correction approval for issue 17. GitHub API independently confirmed both open draft PRs, unmerged, exact heads and base `263c8327413d9d92685521596e3c9d321b311b20`, each adding only bridge-pr-smoke.txt with DOLEVI BRIDGE PR TEST and identical blob `6b4336e4bfe08a898789dbea53c01d0d48fc99c8`. Both issue reports match the transcript and report cleanup=true. Local workspace absence was not independently inspected by the reviewer.

## Scope and next steps

Attended fixed-fixture workflow qualified. Arbitrary application tasks, unattended v0.6 polling and general recovery are not qualified by these pilots. No merge performed. Keep test PRs unmerged. Finish operator manuals, release record and standalone repository migration planning. Documentation commits after the qualified revision are not themselves regression-qualified. No new external-threat hardening required for this milestone.
