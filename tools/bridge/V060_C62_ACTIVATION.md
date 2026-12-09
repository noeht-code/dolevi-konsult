# C6.2 staged activation

The external launcher now supports four fixed operations: Readiness (default), ApproveExecutables, InitializeState, AttendedPilot. All pass external inventory and host readiness before dispatch. Issue is required only for AttendedPilot; Rotate is allowed only for ApproveExecutables. Initialization additionally requires ExpectedRevision and isolated Git configuration/revision checks. All three original unconditional gates remain enabled. No actual activation is authorized by this package.

## Verification
Run the existing full C5.1 regression in a fresh detached LF checkout of the candidate revision. Bootstrap synthetic tests cover wrong manifest for each operation, absence of mutation dispatch, invalid arguments and operation, and valid fixed dispatch. Existing seven bootstrap assertions remain. Expected additional assertions: 14 (21 bootstrap total; 514 functional assertions overall if all other suites unchanged). These are planned counts, not observed results. Synthetic dispatch does not establish real initialization, approval denial, or remote pilot behavior. Those require subsequent gated acceptance.

## Trust boundary
The external launcher must itself be independently authenticated. Direct invocation of repository scripts is not prevented by the launcher; operator procedure is required. Same-user modification and TOCTOU remain outside the protection guarantee. No arbitrary script path or command is accepted. No portability refactoring. New release revision requires fresh manifest and external launcher identity verification before activation.
