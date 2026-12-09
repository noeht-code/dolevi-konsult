# C5.1 readiness checkpoint

Prepared, not Windows verified. Run Test-BridgeC51.ps1 from clean detached design worktree. Expected 309 prior + 9 new functional checks, 16 suites, syntax preflight, then read-only host diagnostic. No Codex, no remote mutation, no permanent state initialization. Host diagnostic may reject legitimate Git configuration; report exact rejected key, never disable protections blindly. Both initialization and attended pilot remain explicitly disabled.

History checks exact normal/corrected sequences, receipt binding, workspace intent and absence after cleanup, orphan state and bounded journal. Tests cover normal history, active run, missing/unconfirmed receipt, orphan intent, wrong phase, environment override, restored history. Actual corrected history and host transport need further evidence. Host report now reads back comment independently; agent remote removed. Workspace intent persisted before clone.

Outstanding before enabling: review actual host diagnostic, trusted revision pin and executable provenance, environment/config isolation (current denylist incomplete; credential helper and URL rewrites may be legitimate), explicit initialization, safe cleanup and actual clone verification, denial classification, remote envelope strictness, report receipt identity retention, corrected history and restart pilots. Current diagnostic reads local config keys only, does not establish sandbox isolation. No production authorization. No app or v0.5 changes.

## First Windows regression — FAIL

At f7fb0ad, 54 syntax checks and first 14 suites passed. Worker suite passed first six scenarios and ReportFailure status/execution count, then failed ReportFailure push count. Preflight suite and host readiness not reached. Root cause unknown; intermittent behavior is a hypothesis, not established. Commit 163c18b adds synthetic scenario result/stage and callback counts before assertions. Run targeted Worker suite three times, stop on first failure, then full C5.1 if all pass. No security gate relaxed; initialization and pilot remain disabled.

## Diagnostic evidence and correction

At 6d28f30 first targeted worker run failed PUBLICATION_GIT_FAILED before scenario output. At bad858e first worker run passed all 56 checks; second failed CleanupFailure before push, at COMMIT, update-index: DESCENDANTS_ACTIVE, active=1, JOB_EMPTY_CONFIRMED. Immediate job count check is confirmed failure mechanism; delayed Windows accounting versus genuinely short-lived descendant remains unresolved. efeeab5 permits up to 1000 ms natural quiescence within original deadline, no command retry or acceptance after forced termination. ed47cdb adds 100 short Git invocations and persistent child rejection (two additional functional assertions). Expected combined 320 functional checks, 16 suites, plus host readiness. Run supervisor stress, five worker regressions, then C5.1. Fix not yet Windows verified. Pilot and initialization remain disabled.

## Windows verification at e17787d

All 54 syntax checks and 16 component suites passed (320 functional checks). Five additional worker suites passed 56 checks each. Two supervisor stress suites each passed 100 Git invocations, natural settlements=0, and persistent child rejection. Original intermittent failure did not recur; positive natural settlement path was not observed in Git stress. Host readiness stopped at TRUSTED_TREE_DIRTY before environment or remote checks. Exact dirty entry unknown. Inspect git status --porcelain --untracked-files=all --ignored without deleting or resetting anything. Pilot and initialization remain disabled.

## C5.1B — read-only trusted environment checkpoint

Manual standard and Bridge-configured status both exited 0 with no output. Supervised status returned an empty string. Separate host readiness accepted the tree and located git/gh/codex, then rejected filter.lfs.clean. Earlier transient TRUSTED_TREE_DIRTY remains unexplained.

Commits c3a38f2, 3396dab, b7ff64a, 993a51d, 8e43eb1 implement scoped process environment (GIT_CONFIG_NOSYSTEM=1, GIT_CONFIG_GLOBAL=NUL, GIT_TERMINAL_PROMPT=0, GIT_LFS_SKIP_SMUDGE=1), restoration in finally, ambient override checks, executable directory checks and SHA256 inventory, explicit expected HEAD and clean status, local config checks without include expansion, and ten synthetic isolation assertions. Host diagnostic uses scoped environment for read-only Git and gh GET. Expected 330 functional checks in 17 suites; not yet Windows verified. No global config changes. NUL behavior must be verified on Windows.

This is not yet a production execution environment: disabled initialization and attended pilot remain disabled; isolated Git push authentication, actual clone, per-workspace config validation, executable allowlist/pinning and independent trusted script provenance, environment allowlisting and remaining C5 gates are outstanding. HEAD check is not independent proof of script bytes before execution; SHA256 inventory is not authenticity verification. No remote mutation or Codex execution authorized by this checkpoint.

### C5.1B Windows verification

At 585ed411077a5b1fca5c2ea0b995f52f768cfb34 the user transcript confirmed 55 syntax checks, 17 suites, 330 functional assertions including all ten isolation assertions. Host readiness stopped after Git and gh inventory, before Codex inventory. Follow-up directory inspection identified the Codex public bin junction pointing to standalone/current/bin; the executable target reported release 0.172.0-x86_64-pc-windows-msvc. No remote GET was reached.

### C5.1C implementation checkpoint

Explicit version-specific Codex path, strict directory validation, executable SHA256 inventory, session binding and revalidation, durable create-only approval records, and supervised independent fixture Git inspection are implemented. Expected 345 assertions across 18 suites, not yet Windows verified. Read-only host diagnostic inventories and binds for that session only; it does not establish durable approval. Actual pilot and initialization remain disabled. Durable approval is not yet wired to pilot lifecycle. Legacy unbound lookup remains for previous test entry points. Other Git call sites must be audited. Hash-to-launch race, same-user tampering and executable dependencies are not eliminated. Git authentication and per-workspace isolation remain outstanding.

### C5.1C push and workspace preparation

Commits 39525e4, 77bf0f6 and 559c644 add a push-only command-line gh credential helper using the bound absolute gh path, reject unbound push, disable clone templates, check regular local config file and allowlist clone config keys, and verify removal of agent remotes. Three additional synthetic assertions bring expected regression to 348 checks across 18 suites. No actual push, clone or helper authentication verified. Config value validation, pre-inspection checks after agent execution, credential isolation from same-user processes, durable approval lifecycle integration and cleanup provenance remain open. No pilot activation.

### C5.1C consolidated regression checkpoint

Expected 357 functional assertions across 20 suites. Added config value and duplicate checks, supervised baseline inspection, recorded workspace cleanup with bounded non-reparse traversal, and local bare-repository create-only push lease tests. Disabled pilot entry now loads durable approval and scopes Git isolation over the lifecycle; disabled initializer requires approval. Both unconditional gates remain. Run Test-BridgeC51.ps1 with explicit ExpectedRevision and CodexVersion 0.172.0. No new Windows results yet. Readiness is read-only and does not approve or initialize anything. Cleanup checks path records, not immutable filesystem object identity; races remain. Real clone, authenticated push, approval provisioning/rotation, complete Git metadata protection and end-to-end negative tests remain release gates. Do not enable either entry point based on this regression alone.

### C5.1C Windows verification at 682c1252bbf2e3a67e6b8ded7e3588c5aa5f04e2

User transcript confirms 60 syntax checks and all 20 functional suites (357 assertions) passed, including 15 isolation, 15 executable identity, 4 cleanup and 3 local publication assertions. Local create-only push succeeded; overwrite was rejected and original ref remained unchanged. Git, gh and explicit Codex 0.172.0 release executable inventory succeeded. Host readiness then stopped at TRUSTED_TREE_DIRTY in Assert-BridgeTrustedRevision. Remote GET was not reached. Cause of dirty status not established; compare ordinary and isolated Git status without modifying the tree. No pilot activation or initialization authorized.

### C5.1C separate host readiness verification

At tested revision 682c1252bbf2e3a67e6b8ded7e3588c5aa5f04e2, subsequent diagnostics returned empty Git status (System.String) in both repository root and tools/bridge, with normal and isolated configuration. The standalone Test-BridgePilotHostReadiness.ps1 then reported HOST ENVIRONMENT PASS and HOST READINESS PASS (READ ONLY), with remote base 263c8327413d9d92685521596e3c9d321b311b20. All three executable hashes matched the preceding inventory. The original TRUSTED_TREE_DIRTY cause remains unresolved; a single uninterrupted full regression plus readiness pass has not been observed at this revision. No security checks were relaxed. Keep both entry-point gates disabled. Authenticated write transport, actual clone, approval provisioning and end-to-end verification remain outstanding.
