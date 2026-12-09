# B3.1 real Codex pilot

Pilot implementation: aa667552db782f0041490e05c842352f719afe93. Status: prepared, not executed. Baseline: 150 checks passed at 8a3e761.

One initial Codex adapter invocation only, after local exact JA. Existing ChatGPT login required; no paid API authorization. Environment API key check is not proof of actual authentication mode or billing. Fixed executable location from previous inventory, shared worker lock, GUID temporary empty Git repository with no remotes, fixed fixture prompt, independent inspection. No retry, push, PR or application edits. PASS requires protocol pass, independent PASS and successful workspace removal. Failure retains workspace for manual review; no raw CLI output published. No remote task authorization claimed for this local pilot.

Limitations: workspace-write and prompt restrictions are not a complete isolation boundary; Git metadata and external/broker processes not comprehensively audited. Native startup watchdog and persistent worker halt remain outstanding. Run attended only, with existing worker stopped. On hang or unconfirmed cleanup, stop and investigate before any restart. No real execution result yet. B3.2 and B3.3 require separate preparation and approval.

## Execution verification

Tested commit 1524d44fe57bb8d6f70556b2afffb227b237ae95. Product owner supplied Windows console transcript showing exact local JA and B3.1 REAL CODEX PILOT PASS. Report: status PASS, attempts 1, protocol CODEX_PROTOCOL_PASS, inspection PASS, cleanup REMOVED, publication false. Fixture length 22 bytes, SHA256 da4141a2fe107ad2dead6e80a30f640ebc3b0b630e83620570de7065969fdc7a. Temporary baseline f930c53cfea6966e11df65fae780dcdb0d76ed93. B3.1 positive local pilot accepted within stated scope. No correction attempted. Actual authentication/billing mode, comprehensive sandbox isolation, external processes, remote authorization and publication not independently verified. B3.2 next; separate preparation and local approvals required. v0.5 and application unchanged.
