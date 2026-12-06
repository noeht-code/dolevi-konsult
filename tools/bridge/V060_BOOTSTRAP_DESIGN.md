# Independent bootstrap trust contract

Status: proposed design; no pilot gate activation.

## Issuance
An independently trusted release environment selects an explicitly reviewed full commit ID. Enumerate committed tools/bridge tree entries, require regular non-executable blobs and restricted ASCII paths, reject duplicates including case collisions, and calculate SHA256 over exact committed blob bytes (not checkout bytes). Sort paths ordinally; serialize ASCII lines as 64 lowercase hex characters, two spaces, path, LF. Store outside the repository. Publish the commit ID, manifest SHA256 and standalone verifier SHA256 through an independently authenticated approval channel. Do not generate reference hashes from the installation being checked. A Git commit alone is not proof of reviewer approval.

## Installation and execution
Install the verifier and manifest outside the agent workspace using an explicitly approved procedure. Verify verifier bytes against the independently obtained digest before executing it, using a trusted OS environment. Verify manifest digest and complete source inventory before loading any Bridge module. Keep executable approvals and all existing task gates independent. Do not silently regenerate or replace approved artifacts. Updates require new explicit approval. The current read-only verifier is a candidate, not an installed launcher.

## Limits
A separate directory is not a security boundary against the same Windows account. Point-in-time checks do not prevent concurrent changes between hashing and execution. A stronger guarantee requires an independently protected execution environment or immutable snapshot with appropriate access controls. No such guarantee is claimed for the attended pilot. Hardlink and alternate-stream policies, path aliases, bounded resource use and actual installation tests remain open. No automatic launch until these limits are reviewed.

## Acceptance
Verify deterministic issuance from committed bytes, rejection of malformed tree entries and case collisions, no overwrite of an existing manifest, rejection of changed manifest/source, and independent verifier digest validation. Test checkout line-ending differences and nested invocation paths. Record exact revision, hashes, environment and observed results. Keep gates closed until explicit approval.
