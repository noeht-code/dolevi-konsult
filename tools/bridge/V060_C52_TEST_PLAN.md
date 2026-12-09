# C5.2 verification plan

Both pilot and initialization entry points remain disabled; executable approval entry point also remains disabled.

## Offline integration
Run Test-BridgeC51.ps1 at an explicitly pinned revision. Existing worker scenarios exercise normal and injected correction, provisioning failure, ambiguous push, wrong ref, wrong PR, cleanup failure and report failure. Each now additionally checks readiness after releasing and reacquiring locks, and rejects replay of the same task. This simulates restart of the guard, not an operating-system crash. No live remote writes or Codex calls are authorized by this test.

## Future attended verification (not authorized yet)
1. Review all source and regression results, including the prior unexplained TRUSTED_TREE_DIRTY.
2. Verify actual disposable clones, executable approval creation/rotation, and credential-helper transport under the isolated environment.
3. Obtain explicit approval before enabling any entry point or creating a live fixture issue.
4. Normal fixture: one Codex execution, exact commit, unique branch, draft PR, readback, cleanup and report.
5. Injected fixture: independent failure, distinct local correction approval, exactly two executions, same publication checks.
6. Negative cases: initial denial, correction denial, changed evidence or task, replay, ambiguous transport and interrupted state. No automatic retry.
7. Inspect remote artifacts and close test PRs unmerged only after explicit review.

## Limitations
Synthetic transport does not establish authenticated write readiness. Lock reacquisition does not establish power-loss durability. Same-user concurrent mutation is not a security boundary. Existing gates must remain until review and explicit authorization. No application changes or merges.
