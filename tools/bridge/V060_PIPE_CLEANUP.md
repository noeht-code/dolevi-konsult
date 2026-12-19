# B2 pipe cleanup hardening

Implementation head: 1b7d46b0b9fbc818a4236ea21bdf51687810f447. Not execution verified.

Input write and close run on a dedicated task while output drains. Kernel handles close before asynchronous stream disposal. Supervisor waits up to five seconds for job termination confirmation and five seconds for stream cleanup. Unconfirmed cleanup returns CLEANUP_BLOCKED, discards output and latches subsequent launches in the current script scope. Adapter rejects this status. No automatic retry. Latch is not persistent across processes or restarts; future trusted worker must stop and require manual review on this outcome. Outstanding synchronous pipe operations may survive as background tasks if external handles remain; bounded waiting is not proof of cancellation. Native API calls and startup are not independently watchdog bounded.

Additional checks: unread input timeout, bounded cleanup, concurrent input/output, excessive input rejection, synthetic cleanup latch rejection, and adapter rejection (the unread input case has two assertions; total six new checks). Expected full regression 150 checks, not 149. Synthetic latch does not prove actual externally retained handle timeout. No real Codex execution. B2 closure pending Windows results and review.

## Final B2 regression

Tested commit 8a3e7618d057770b7a64157a30851483ee22ea76. Product owner supplied Windows console transcript: all ten suites and 150 checks passed, including FULL B2 FINAL REGRESSION PASS. Counts: 23, 11, 9, 14, 12, 12, 27, 13, 21, 8 respectively. All six added assertions passed. Unread input and concurrent IO fixtures passed; latch assertion is synthetic, not evidence of actual external handle cancellation. B2 planned component regression complete. Proceed to design of isolated, explicitly authorized B3 pilot only, with no publication and no production tasks. Persistent worker stop on unconfirmed cleanup, external/broker process containment, native startup watchdog, real Codex sandbox compatibility and full authorization remain open. No real Codex execution or AUT-0601..0608 end-to-end acceptance inferred. v0.5 and application unchanged.
