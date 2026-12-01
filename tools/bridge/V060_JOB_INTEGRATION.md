# B2 job integration

Implementation commit: 07ea46e376d1c7c365085e9e99fd0dd92b5893a1. Status: implemented, not execution verified.

The supervisor now requires StartRedirected with STARTUPINFOEX JOB_LIST and HANDLE_LIST, suspended creation and resume only after stream setup. No fallback to uncontained execution. The original Start method remains for isolated legacy component tests only. Windows support for JOB_LIST is required. Job accounting must report zero active processes before successful result. Failure cleanup attempts TerminateJobObject and checks active count; job close remains kill-on-close. Captured text limit unchanged; input limited to 4096 characters. No total process memory limit.

Expected full regression: 144 checks across ten suites (previous 140 plus three supervisor checks and one adapter rejection). Crash fixture now uses redirected atomic launch. Prior results remain historical, not verification of this revision. Native argument parsing, real Codex sandbox compatibility, external/broker-created processes, synchronous pipe disposal under abnormal conditions, and end-to-end authorization/publication remain unverified. No actual Codex execution authorized. B2 remains open pending Windows regression and review.
