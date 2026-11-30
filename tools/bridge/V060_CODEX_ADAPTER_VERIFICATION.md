# v0.6.0 Stage B1 Codex adapter verification

Date: 2026-11-30.
Tested commit: 6194a4162326e6395718ea17168b1a03b42e8500.
Source: product owner supplied Windows PowerShell console transcript.

Observed 96/96 individual PASS lines and seven final PASS markers: 23 decision, 11 state, 9 inspection, 14 observed evidence, 12 local approval, 12 simulated loop, 15 Codex adapter checks.

B1 component checks: initial fixed prompt, correction fixed prompt, distinct prompts, fixed restrictions, valid event stream, nonzero exit, empty stream, malformed JSON, missing completion, duplicate completion, error event, failed event, missing message, wrong message, completion not final.

No real Codex invocation was exercised. The stricter event protocol has not been validated against actual CLI output. Prompt restrictions are not enforcement. Adapter must not be used as a standalone authorized runner. Timeout/process termination, trusted workspace and authorization integration, real interactive approval, concurrency, crash recovery and actual publication gate remain outstanding. B2, B3 and C remain outstanding. No end-to-end AUT-0601..0608 pass or pilot authorization inferred. v0.5 and WP status unchanged.
