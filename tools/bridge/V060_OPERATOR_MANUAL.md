# Operator manual — v0.6.0 attended fixture edition

## Roles
Product owner authorizes exact tasks and corrections locally. Technical lead defines scope, independent acceptance checks and reviews GitHub evidence. Codex implements the bounded task. Bridge coordinates execution, checks and draft publication; it never merges.

## Qualified installation
Windows PowerShell 5.1, Git, GitHub CLI authenticated as noeht-code, Codex CLI 0.172.0 authenticated through ChatGPT. No paid API authorized. Use the exact qualified revision f9a806b047c3d30437d71ed85b8f0373a07e3874, not the documentation branch tip. Existing operator installation: $HOME\Dolevi-Bridge-v060-RC4; external launcher and verifier: $HOME\Dolevi-Bridge-Trusted-RC2. Manifest Bridge-v060-RC4-Manifest.txt, SHA256 66944e7b6837e97879f798aff122ca1d827bb83a5568032bc03efa7c87f1a87d. See V060_RC4_QUALIFICATION.md.

For a new installation use a fresh detached LF worktree, independently verify external launcher/verifier and source inventory, then invoke Start-BridgeVerifiedReadiness.ps1 with Operation Readiness, ApproveExecutables and InitializeState in that order. Do not initialize existing state. Use the same RepositoryRoot, VerifierPath, ManifestPath, ExpectedVerifierSha256, ExpectedManifestSha256, ExpectedRevision and CodexVersion parameters for each operation. Existing installation already activated and recovered.

## Run
Technical lead creates a fresh GitHub issue with exact dolevi-task-2 JSON: schema, taskId BRIDGE-<issue number>, mode v060-fixture or v060-fixture-injected, base current develop/1.10.0 commit, scope bridge-pr-smoke.txt, fileContent DOLEVI BRIDGE PR TEST. No other tasks supported. Invoke verified launcher with Operation AttendedPilot and Issue number. Read identity and type JA only if intended. For injected mode, review failure evidence and authorize one correction with JA. A PASS produces one draft PR and issue result. Review exact diff, base/head and result; never merge test fixtures. Close test PR and issue after review if authorized.

## Failure and maintenance
Stop on MANUAL_REVIEW or nonzero exit; retain transcript, active marker, journal, claims, workspaces and any remote effects. Do not delete state or replay an issue. Recover-BridgeFirstPilot.ps1 is only for the first run with exactly RUN_CREATED and APPROVAL_CONSUMED and OPERATIONAL_FAILURE; it is not general recovery. Its real use for issue 16 is recorded. Do not use it for subsequent failures. Keep old workspaces until reviewed. Executable changes require explicit approved rotation. Keep external manifest and qualified revision paired. No unattended v0.6 polling or arbitrary project changes supported. Do not run older workers to bypass v0.6 controls.
