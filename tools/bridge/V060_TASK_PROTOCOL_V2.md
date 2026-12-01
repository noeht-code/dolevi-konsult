# Task Protocol v2 — C2.1
Status: implemented pure validator, Windows verification pending.
Implementation f8f8d5cc756b2b0f67f1ffff7680025d623f8a89; tests 373fc62194e0a9e2eb920724de81deea308e7af2 (27 expected checks).
Repository fixed to noeht-code/dolevi-konsult; author noeht-code; state OPEN; target branch develop/1.10.0. Caller supplies trusted observed metadata and current branch SHA; validator does not fetch or authorize.
Example (illustrative SHA, not an actual task):
```json
{"schema":"dolevi-task-2","taskId":"BRIDGE-42","mode":"v060-fixture","base":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","scope":"bridge-pr-smoke.txt","fileContent":"DOLEVI BRIDGE PR TEST"}
```
Exactly six case-sensitive fields, any order, no duplicates or unknown fields. Restricted flat JSON subset with ASCII unescaped string keys and values, JSON whitespace, maximum 4096 characters. No markdown wrapper, comments, escaped strings, nested values, arrays or free-form instructions. Base lowercase 40 hex, equals supplied current target SHA. Task ID matches positive issue number. Only fixed fixture scope and content. Modes v060-fixture (normal) and v060-fixture-injected (explicit deterministic test injection, future trusted runner only). Mode included in exact body hash and future approval. No injection implementation here.
Return identity schema dolevi-task-identity-2, issue, repository, taskId, mode, base, scope, taskHash (SHA256 exact UTF8 body, no trimming or reserialization). Validation is not authorization. No network, queue, claims, Codex or publication. Future C2.2 remote adapter must independently fetch exact issue body and current base, validate transport/envelope, reject ambiguous failures, then local approval and claim binding in subsequent steps. No arbitrary task support, no production authorization, no v0.5 or app changes.
Tests: normal and injected mode, whitespace-sensitive hash, exact SHA256, wrong issue/repo/author/state/base, 18 malformed or unsupported body cases. Syntax preflight and Windows execution required.

## Windows verification

Product owner transcript at 69767c0dd2afd0eb6a82dd2a5490af2f7813656f confirms both syntax checks and all 27 functional checks passed; FULL C2.1 VERIFICATION PASS. Component accepted within scope. Historical total 208 functional checks across revisions, five syntax checks and seven local pilots; not a combined regression.

## Delivery cadence

Product owner requested larger development increments. Consolidate C2.2 through C2.5 into a coherent authorization/runner delivery where feasible, with modular commits and automated tests retained. Combine local verification into a single gated command where possible. Keep explicit authorization, failure stops, independent tests and remote mutation gates unchanged. Subsequent C3/C4 integration may be grouped where dependencies permit; C5 attended end-to-end pilots and C6 release approval remain separate safety gates. No background execution implied. No production authorization.
