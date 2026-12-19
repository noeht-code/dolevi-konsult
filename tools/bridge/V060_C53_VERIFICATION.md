# C5.3 Windows regression verification — 2026-12-07

Observed user-supplied PowerShell transcript, 706 lines. Exact tested revision: 32a5bc1ab294a253c0e59d0a61bc4c00b0d840ae. Fresh detached LF worktree Dolevi-Bridge-v060-C53-Final. Codex 0.172.0.

Counted 74 syntax passes, 28 suites and 500 functional assertions, all passing. Suite counts in execution order: 23,11,9,14,12,12,27,13,23,8,16,15,27,45,81,9,21,15,4,3,9,17,30,10,11,15,13,7.

Observed FULL C5.1 COMPONENT REGRESSION PASS; HOST ENVIRONMENT PASS; HOST ACCOUNT PASS (READ ONLY); HOST READINESS PASS (READ ONLY); FULL C5.1 READINESS PASS. Remote base 263c8327413d9d92685521596e3c9d321b311b20.

Normal and injected worker scenarios passed; invalid report receipt produced MANUAL_REVIEW at REPORT and blocked restart/replay. Host report POST/GET doubles passed all 30 publication assertions. Phase transition tests passed all 13, including retained active marker and blocked restart. Synthetic bootstrap passed all seven; rejected inputs never loaded readiness code. Process supervisor: 100 short Git processes, natural settlements=0; persistent child rejected and job emptied.

Observed executable SHA256:
- git.exe: 78211C7ED73988DA93A6D8A33D47EC6187F464D7EA2A9A00C182BBD7A1ECF30F
- gh.exe: 77437DEFC10C5CF35CA0D25D626D58A5210DE8AD10BF270C02DF4630754BCD69
- codex.exe: 3F42B12274B353ECB3EC555E6C8D0A43F6C6CB29C3A546179BC12DEE4855DEB6

Limits: synthetic bootstrap is not an independently authenticated production installation; simulated publication is not live publication. Read-only host readiness does not authorize mutations. All three gates remain closed. No merge or release approval. Next: independent installation and bootstrap readiness, then explicitly approved disposable pilot. Retain hardcoded bindings per product owner decision unless concrete security risk or defect.
