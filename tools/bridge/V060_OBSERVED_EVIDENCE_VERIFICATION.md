# v0.6.0 observed evidence verification

Date: 2026-11-30.
Tested commit: 0fad0b33a534ff4d0e5e20098d03f1ead745ccd6.
Source: product owner supplied Windows PowerShell console transcript.

Observed 57/57 individual PASS lines and four final PASS markers: 23 decision, 11 state, 9 inspection, 14 observed evidence checks.

New checks: observed digest, altered length, altered content hash, no approval, changed content same length, already passing, changed scope, changed task, expired approval, legacy approval rejected, rejections do not consume, observed approval consumed, marker binds observed digest, replay rejected.

Component integration scope only. Fresh inspection binds observed bytes and length before consumption; this does not establish protection against changes after inspection. Interactive local approval, persisted record provenance, fresh remote task/base retrieval, worker integration, concurrent consumption, crash recovery, link and Git environment hardening and end-to-end AUT-0601..0608 remain outstanding. No Codex execution or publication reported. No pilot authorization inferred. v0.5 and WP status unchanged.
