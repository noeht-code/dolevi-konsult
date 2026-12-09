## Verified C5.3 regression — 2026-12-07
Exact tested revision 32a5bc1ab294a253c0e59d0a61bc4c00b0d840ae: 500/500 functional assertions, 28/28 suites, 74/74 syntax checks, full read-only host readiness including account PASS. See tools/bridge/V060_C53_VERIFICATION.md for evidence and limits. Next independent installation/bootstrap readiness; all three gates remain closed. No merge or release approval.

## Environment binding review — 2026-12-07
See V060_ENVIRONMENT_PORTABILITY.md for the observed hardcoded names, repository/branch/host bindings, executable and platform assumptions, pilot restrictions and migration policy. Distinguish approved installation policy from platform adapters and protocol invariants. Never turn task-controlled input into trusted configuration. Review is targeted, not exhaustive.

## C5.3 verified checkpoint — 2026-12-07
Windows regression at 1292529b88e8a11bb5507dc70be6b0853c069810 completed all 25 suites and 70 syntax checks; planned assertion total 436. Component regression and read-only host readiness passed. Earlier 478cd51 failed the reserved output name test. Checking the literal leaf before GetFullPath (1292529) resolved the observed failure in both standalone and full regression; exact underlying Windows exception was not captured. Preserve pre-normalization and post-normalization validation. No real publication or independent bootstrap installation was exercised. All pilot gates remain closed.


## C5.3 bootstrap lessons (pending execution verification)
Reference manifests must originate from approved committed bytes, not the checkout being verified. Separate verifier and issuer candidates avoid circular trust; independent approval and installation remain necessary. Raw-byte Git reads avoid CRLF normalization. Reject empty trusted inventories, index concealment flags and hardlinked metadata; check packed-refs before reading. Point-in-time checks do not establish same-user isolation. Issuer process handling lacks Job Object descendant containment; do not claim equivalence with the production supervisor. See V060_BOOTSTRAP_DESIGN.md. Planned regression: 25 suites, 436 assertions (estimate), prior verified baseline d3719d0 with 404 assertions. No new execution evidence.

# Development Bridge knowledge base
Status: living engineering reference, not release authorization. Updated 2026-12-06.
Owner: product owner approves scope and risk; technical lead maintains design and evidence; implementation agent implements/tests. English documentation, Swedish discussion.

## Reading map
- Current status: docs/HANDOVER.md and V060_C52_VERIFICATION.md; check branch head and distinguish historical design status from current evidence.
- Architecture and decisions: V060_DESIGN.md, V060_C1_INTEGRATION_DESIGN.md, V060_TASK_PROTOCOL_V2.md, V060_PACKAGE1.md, V060_PACKAGE2.md.
- Historical protocols: PROTOCOL.md, PR_PILOT.md, POLLING_PILOT.md, VERIFICATION_V04.md, VERIFICATION_V042.md.
- Process containment: V060_JOB_INTEGRATION.md, V060_JOB_OBJECT_VERIFICATION.md, V060_PIPE_CLEANUP.md.
- Real local agent evidence: V060_B31_PILOT.md, V060_B32_PILOT.md, V060_B33_PILOT.md.
- Outstanding review: V060_C52_REVIEW.md, with readiness subsequently observed in V060_C52_VERIFICATION.md.

## Transferable architecture
Separate control plane (trusted task validator, approvals, independent tests, journal and publisher) from disposable agent workspace. Treat agent messages as untrusted claims, not acceptance evidence. Bind exact task bytes, immutable base, scope, attempt and observed failure digest to explicit local approval. Consume before execution; never infer human authorization from shared remote identity. One correction only, for deterministic content failure, never for security or ambiguous process failure. Publish from a separate clean workspace, draft PR only. Record intent before external mutation; independently read back results; halt on ambiguity. Preserve claims and evidence. No automatic merge, upgrade or recovery.

## Lessons and failure modes
- Cross-version locks differed: legacy approvals/worker.lock versus root worker.lock. Acquire both in fixed order; old workers do not honor new halt state. See C1 design.
- Windows native process supervision requires bounded concurrent stream draining, input handling, process-tree containment and confirmed cleanup. Empty stdin pipe race and transient descendants required fixes; see pipe and Job Object evidence. A process-local latch alone cannot survive restart.
- Codex executable discovery traversed a junction to a mutable current release. Explicit versioned path and hash binding are preferable; reapprove updates. This does not pin every dependency or establish same-user isolation.
- Default Git templates created sample hooks and failed strict metadata policy; use empty templates and verify actual clone behavior.
- Offline PR mock omitted --input -; exact command contracts and negative tests matter. Mock success is not live transport evidence.
- Git system autocrlf=true produced CRLF working bytes despite LF blobs. Git status sometimes reported clean while raw hashes differed. Bridge-local LF attributes plus fresh worktree produced 102/102 matching blobs and complete readiness at d3719d0. Existing git restore did not rewrite all files. Strong causal evidence, not proof of every intermittent failure. Raw blob verification added at 9a9905d, not yet Windows verified.
- Explicit branch fetch refspec was necessary in the existing clone. Pin exact revision, check checkout exit status, never assume fetch succeeded.
- Preserve failed test evidence as well as successes; distinguish fixture defects from production defects. Never count repeated tests twice or label a later commit tested based on an earlier run.

## Environment upgrade checklist
Inventory OS, PowerShell/runtime, Git, gh, Codex version and executable hashes, sandbox flags, authentication/account, billing authorization, repository visibility and API contracts. Re-read current vendor documentation before changing assumptions. Compare capabilities and trust boundaries; do not copy Windows-specific Job Objects or Git NUL configuration to another OS unchanged. Reassess process descendants/brokers, symlinks/hardlinks, filesystem durability, credential exposure and remote races. Recreate disposable LF checkout; verify source bytes before loading trusted scripts using an independently trusted launcher. Run offline positive/negative regression, actual local agent pilots, read-only remote readiness, then explicitly authorized disposable end-to-end pilots. Record exact revisions, versions, commands, results and unresolved risks. No real data or secrets in public repositories. No paid API without explicit authorization.

## Documentation maintenance contract
For every material decision record context, alternatives, rationale, constraints, implementation revision, verification evidence and remaining risk. For every incident record symptom, reproduction, failed hypotheses, root cause confidence, fix and regression. Update handover and this index at milestones; retain historical records. Use labels proposed, implemented, observed, blocked; never conflate them. Keep role-specific operator, technical maintainer and agent instructions separate from architecture. Before release complete installation, operation, manual recovery, upgrade/rollback and acceptance traceability manuals. These manuals are not yet complete; no recovery procedure is authorized by this document.

## Known limits
Same-user hostile software is outside current boundary; no atomic GitHub cross-service transaction; no proof of power-loss durability, full dependency provenance, least-privilege credentials or unattended operation. Linked worktree readiness is not standalone clone isolation. Live v0.6 publication and release remain unapproved. All three entry-point gates must stay closed until explicit approval.

## C5.3 integrity increment (implemented, not execution verified)
Raw tracked Bridge blob comparison supplements status (9a9905d); packed replacement refs rejected (6b62093); tests for raw LF/CRLF, missing file and packed refs (9190b71, e7c6638). Disposable workspace index policy accepts only normal uppercase H entries from git ls-files -v, rejecting assume-unchanged and skip-worktree (2813cd5); three tests cover both flags and restoration (b02de218). Expected regression total 412 assertions, not observed. Reject rather than clear flags automatically: clearing could hide evidence and mutate an untrusted workspace. This check is not a full index parser, hardlink detector or independent pre-execution provenance verifier. Real clone compatibility and remaining security work still open. All pilot gates remain closed.

## Platform portability and hardlink checks
PowerShell 7 is cross-platform; the current Bridge targets Windows PowerShell 5.1 and is not verified on macOS. Preserve protocol, authorization, state machine, correction decisions, independent acceptance logic and publication contracts as portable concepts. Future platform adapters should isolate process containment, filesystem identity/link counts, executable discovery, state paths, credential storage, null device and command quoting. Windows Job Objects and kernel32 APIs cannot run unchanged on macOS. Reassess containment guarantees rather than assuming Unix process groups are equivalent. No macOS implementation in current scope.
Windows metadata hardlink detection uses GetFileInformationByHandle (0feb2af), with three real filesystem test cases (accdfa9). Expected regression total 415, not observed. Current check covers Git metadata, not every workspace file; it is a point-in-time check, not protection against concurrent same-user changes. Native API errors must stop execution. Future macOS adapter must independently verify equivalent filesystem semantics.
