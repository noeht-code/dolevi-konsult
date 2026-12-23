# Development workflow — 2026-12-22

Use one generic Bridge order per change. Candidate `0a7f07af28803ffdbaddee2b64c618eeaa5b2161` awaits an actual Windows receipt before qualification. The phase 1 baseline is `6ffac23c0ad41e7d62f37f467196c793a316a41a`.

1. ChatGPT owns requirements and defines scope, allowed paths and acceptance criteria. The owner launches one order against the agreed base.
2. Codex reads project guidance and code, implements within scope, runs relevant local tests and reports commands, results, limitations and design decisions. Keep public evidence free of secrets, real customer data, invoices and raw backups.
3. Bridge checks scope. ChatGPT independently reviews the diff and evidence against the requirements. A passing Bridge result alone cannot establish functional acceptance.
4. The owner approves and merges after review. Record the receipt and merge reference with the issue. Release approval is separate.

No task-specific profiles, auto-merge, pilot replay, new paid API or routine full Bridge regression per order. Select tests for the changed behavior. Keep English documentation and Swedish owner discussion.

## Verification history

The previous operational owner-start revision `2e2a0317ede3f5d4be1ea923ce4f3dc54f048b54` was verified through [#36](https://github.com/noeht-code/dolevi-konsult/issues/36) and [PR #37](https://github.com/noeht-code/dolevi-konsult/pull/37), generation 5 COMPLETE. That receipt applies only to the previous revision.

Earlier milestones include the [read-only smoke test](https://github.com/noeht-code/dolevi-konsult/issues/1#issuecomment-7175362810), [v0.4.2 validation](../tools/bridge/VERIFICATION_V042.md) and [v0.5 Windows polling pilot](https://github.com/noeht-code/dolevi-konsult/issues/13#issuecomment-7176926836). These are historical records. This documentation order supersedes the unqueued exact-byte task [#38](https://github.com/noeht-code/dolevi-konsult/issues/38). Leave it untouched.
