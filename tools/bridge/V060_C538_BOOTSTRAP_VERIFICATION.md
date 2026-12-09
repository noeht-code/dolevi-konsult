# C5.3.8 external bootstrap verification

Date: 2026-12-07. Tested revision: `32a5bc1ab294a253c0e59d0a61bc4c00b0d840ae`.

Operator transcript confirms external manifest generation (113 files, 11940 bytes), launcher identity, external manifest verification, bootstrap inventory, host environment, host account, host readiness and bootstrap readiness PASS (read only).

Manifest SHA256: `ba85043b0cd46e8a72297069b21693631106f5318e1cc707171a647feb60ddfa`.

Independent container calculation confirms all 113 archive file SHA256 values match the uploaded manifest, with identical path sets. GitHub tree independently returned 113 regular blobs, not truncated. The archive was supplied by the operator; direct independent download was unavailable. The sorted archive Git blob ID list SHA256 (space-separated lowercase IDs) is `73ad213b5e7ee5e7e561ec6ccce6f102387b5a58f407418b6c885ed8c889291d`. On 2026-12-07 the archive was reopened and all 113 Git blob IDs recomputed as SHA1 of ASCII `blob <byte-length>` followed by NUL and raw file bytes. The ordinal path-sorted ID sequence matched the independently retrieved GitHub tree in all 113 positions. All manifest SHA256 values and path sets also matched. C5.3.8 PASS. This is Git SHA1 object identity verification, not an independent SHA256 download from GitHub.

Host remote base: `263c8327413d9d92685521596e3c9d321b311b20`. Codex 0.172.0. All three executable hashes matched prior inventory. No remote pilot mutation authorized. No gate changes. Same-user filesystem and concurrent modification limitations remain. Documentation commit is not the tested release revision.
