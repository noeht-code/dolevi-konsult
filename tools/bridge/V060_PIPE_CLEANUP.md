# B2 pipe cleanup hardening

Implementation head: 1b7d46b0b9fbc818a4236ea21bdf51687810f447. Not execution verified.

Input write and close run on a dedicated task while output drains. Kernel handles close before asynchronous stream disposal. Supervisor waits up to five seconds for job termination confirmation and five seconds for stream cleanup. Unconfirmed cleanup returns CLEANUP_BLOCKED, discards output and latches subsequent launches in the current script scope. Adapter rejects this status. No automatic retry. Latch is not persistent across processes or restarts; future trusted worker must stop and require manual review on this outcome. Outstanding synchronous pipe operations may survive as background tasks if external handles remain; bounded waiting is not proof of cancellation. Native API calls and startup are not independently watchdog bounded.

Five additional checks: unread input timeout, bounded cleanup, concurrent input/output, excessive input rejection, synthetic cleanup latch rejection, and adapter rejection (the unread input case has two assertions; total six new checks). Expected full regression 150 checks, not 149. Synthetic latch does not prove actual externally retained handle timeout. No real Codex execution. B2 closure pending Windows results and review.
