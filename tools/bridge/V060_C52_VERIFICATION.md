# C5.2 Windows verification

Observed revision: 923ea67e47c0bc2926bd669614595526bf66e361.
User-provided Windows transcript: 66 syntax checks, 23 component suites, 404 functional assertions passed. Host publication suite also passed independently (10 assertions, not counted twice). Worker package 72, rotation 9, metadata 12, host publication 10. FULL C5.1 COMPONENT REGRESSION PASS observed.

Executable inventory succeeded for Git, gh and Codex 0.172.0 with hashes matching prior C5.1 evidence. Host readiness failed at TRUSTED_TREE_DIRTY before remote base read. Full readiness is not confirmed. Root cause remains unknown. Diagnostic commit 4dd779666bbbffd32a9c88ef0238871a34769f97 prints local status type, length and JSON-escaped status only on failure; rejection remains unchanged. This diagnostic revision has not been tested.

Earlier fixture defects: default Git template created sample hooks; simulated PR POST matcher omitted --input -. Both corrected and verified by this run.

All pilot gates remain disabled. No live publication, initialization, or executable approval authorized. Remaining safety limitations in V060_C52_REVIEW.md still apply.

## Follow-up: complete readiness pass

Observed revision: d3719d0b06ed1fe5f4c32ee8426e3fc41e5530b9.
The Bridge-local .gitattributes pins LF. Existing checkout retained CRLF even after git restore; standalone host readiness passed but raw blob mismatch remained. A fresh detached worktree Dolevi-Bridge-v060-LF created with core.autocrlf=false yielded LF for all 102 tracked Bridge files and matching raw blob hashes for all 102.

User Windows transcript confirms 66 syntax checks, 23 component suites, 404 functional assertions, FULL C5.1 COMPONENT REGRESSION PASS, HOST ENVIRONMENT PASS, remote base 263c8327413d9d92685521596e3c9d321b311b20, HOST READINESS PASS (READ ONLY), FULL C5.1 READINESS PASS in one run. Dirty-tree negative test still rejected extra.txt. No unexpected failures observed. Line ending mismatch is a strongly supported explanation, not an isolated proof of every prior intermittent failure.

Use the LF worktree for subsequent development verification. Linked worktree metadata is not evidence of standalone clone isolation. No live pilot, release or gate activation approved. Remaining security review items remain open. This documentation-only commit is not itself the tested revision.
