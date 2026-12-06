# C5.2 Windows verification

Observed revision: 923ea67e47c0bc2926bd669614595526bf66e361.
User-provided Windows transcript: 66 syntax checks, 23 component suites, 404 functional assertions passed. Host publication suite also passed independently (10 assertions, not counted twice). Worker package 72, rotation 9, metadata 12, host publication 10. FULL C5.1 COMPONENT REGRESSION PASS observed.

Executable inventory succeeded for Git, gh and Codex 0.172.0 with hashes matching prior C5.1 evidence. Host readiness failed at TRUSTED_TREE_DIRTY before remote base read. Full readiness is not confirmed. Root cause remains unknown. Diagnostic commit 4dd779666bbbffd32a9c88ef0238871a34769f97 prints local status type, length and JSON-escaped status only on failure; rejection remains unchanged. This diagnostic revision has not been tested.

Earlier fixture defects: default Git template created sample hooks; simulated PR POST matcher omitted --input -. Both corrected and verified by this run.

All pilot gates remain disabled. No live publication, initialization, or executable approval authorized. Remaining safety limitations in V060_C52_REVIEW.md still apply.
