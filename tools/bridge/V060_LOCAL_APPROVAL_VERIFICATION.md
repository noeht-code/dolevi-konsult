# v0.6.0 local approval verification

Date: 2026-11-30.
Tested commit: 490bb71629d52ec031427136cd34f0bd284b4c6c.
Source: product owner supplied Windows PowerShell console transcript.

Observed 69/69 individual PASS lines and five final PASS markers: 23 decision, 11 state, 9 inspection, 14 observed evidence, 12 local approval checks.

New checks: lowercase denied, denial, missing approval, persisted approval, round trip evidence, round trip expiry, overwrite rejected, changed task rejected, stored approval consumed, stored replay rejected, recreation rejected, malformed record rejected.

Component integration scope only. Tests use simulated approval and temporary directories. Actual interactive Read-Host dialogue was not exercised. Local storage is not a security boundary against same-user software. Worker lock enforcement, fresh remote task/base retrieval, trusted state provenance, concurrent consumption, crash recovery, link/Git environment hardening and end-to-end AUT-0601..0608 remain outstanding. No Codex execution or publication reported. No pilot authorization inferred. v0.5 and WP status unchanged.
