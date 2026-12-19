# Environment bindings and future migration inventory

Status: targeted static review at 45c2359; not an exhaustive repository scan or runtime verification. Current Windows pilot remains deliberately restricted.

| Binding / literal | Observed location | Future treatment |
|---|---|---|
| noeht-code/dolevi-konsult, noeht-code | BridgeTaskValidator, BridgeWorkerHost, BridgeWorker receipt validation | Approved installation policy: repository and authenticated principal; consider stable numeric IDs. Never accept these from an Issue. |
| develop/1.10.0, origin, exact fetch refspec and branch config keys | BridgeWorkerHost, Test-BridgePilotHostReadiness | Bind approved base branch, remote and exact derived refspec together. Review all validation and publication sites, not just clone. |
| github.com, api.github.com, HTTPS clone URL and credential helper host | BridgeWorkerHost | Approved host policy; explicitly bind all API calls to host. Reassess enterprise hosting and credential helper behavior. |
| git.exe, gh.exe, codex.exe | BridgeExecutableIdentity, BridgePilotPreflight, BridgeCodexAdapter, BridgeWorkerHost | Platform-specific executable inventory with independently approved paths and hashes. |
| HOME/.codex/packages/standalone/releases/<version>-x86_64-pc-windows-msvc/bin/codex.exe | BridgeExecutableIdentity | Replace discovery with platform adapter; retain explicit version and hash approval. |
| LOCALAPPDATA/DoleviBridge | Invoke-BridgeAttendedPilot | Platform state directory adapter; preserve both locks, durable claims and migration rules. |
| Windows drive paths, backslashes, NUL, Windows PowerShell | Start-BridgeVerifiedReadiness, BridgePilotPreflight, Test-BridgeC51 | Platform path, null-device and runtime adapters. Review aliases, links, case and quoting. |
| windows.sandbox=elevated, workspace-write, ignore-user-config, ephemeral, JSON CLI protocol | BridgeCodexAdapter | Revalidate against installed Codex release and platform; do not silently weaken sandbox or protocol. |
| JA, 15-minute approval | BridgeExecutableIdentity, Invoke-BridgeAttendedPilot | Approval UI and policy; preserve explicit consent, expiry and evidence binding. |
| bridge-pr-smoke.txt, DOLEVI BRIDGE PR TEST, BRIDGE PR PASS, fixture modes | BridgeTaskValidator, BridgeCodexAdapter, BridgeWorkerHost | Intentional pilot restrictions. Replace only with reviewed task capability and independent acceptance contract. |
| Draft PR title/body and no-merge policy | BridgeWorkerHost | Presentation text may become configurable; draft-only and no-merge remain enforced policy. |
| Schema identifiers, phase names, hash lengths and Git mode 100644 | BridgeWorker, BridgeLifecycleGuard, BridgeTaskValidator, BridgeWorkerHost | Versioned protocol invariants, not ordinary configuration. Migration requires compatibility tests; Git object format changes require explicit redesign. |
| Resource limits, timeouts and retry limits | Cross-cutting review item; exact values to inventory before migration | Reviewed bounded policy; never unlimited or task-controlled. |

## Migration rules
Separate installation policy, platform adapters, task capability policy and versioned protocol. A trusted operator approves policy independently of agent workspaces; bind policy identity to approvals and run evidence. No automatic migration or fallback to weaker defaults. Search code, tests, scripts, docs and legacy entry points for old literals before release. Update test doubles and negative tests alongside production bindings. Revalidate actual GitHub identity, repository permissions, billing authorization, process containment, storage durability and full regression on the target environment. Do not copy Windows Job Objects or kernel32 hardlink checks unchanged to macOS.

## Current limitations
The review does not prove all hardcoded values have been found. Shared account identity is not human approval; login names can change. Separate directories do not isolate same-user processes; hash checks are point-in-time. Current bootstrap is read-only and requires independently authenticated launcher, verifier and manifest. No refactoring or gate activation is authorized by this document.

## Product owner decision — 2026-12-07
Retain current hardcoded bindings in v0.6.0. Document them for future environment upgrades; do not refactor them now unless a concrete security risk or functional defect requires a change. Future portability architecture is a proposal, not current implementation scope.
