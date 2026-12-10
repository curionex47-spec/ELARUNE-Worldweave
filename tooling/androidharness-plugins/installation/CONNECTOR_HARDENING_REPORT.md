# Connector Hardening Report

**Date:** 2026-12-10
**Scope:** `himesh-polyhaven-assets`, `himesh-ambientcg-assets`, `himesh-kenney-assets`
**Method:** live API calls, a headless MCP stdio probe, and a hardening suite that exercises the
real guard code with injected fetches and a real filesystem sandbox.

**Totals: 70 checks — 69 passed, 0 failed, 1 blocked by upstream policy.**

| Suite | Total | Passed | Failed | Blocked |
| --- | --- | --- | --- | --- |
| MCP protocol + live providers (`test-mcp.js`) | 31 | 30 | 0 | 1 |
| Hardening guards (`test-hardening.js`) | 39 | 39 | 0 | 0 |

---

## 1. Defects found and their exact fixes

### D1 — Automatic redirects bypassed host validation (all three)
**Found:** every server used `fetch(url, { redirect: 'follow' })`. A provider (or an on-path
compromise) could redirect to any host, and the bytes would be written into the project with no
host check on the final hop.

**Fix:** `redirect: 'manual'` plus `fetchWithRedirects()`. Each hop's `Location` is resolved
against the current URL and validated **before** the next request is issued. It rejects
non-`https` schemes, embedded credentials (`user:pass@`), unapproved hosts, a missing `Location`,
loops (visited-set), and more than `MAX_REDIRECTS = 3` hops. Redirect response bodies are cancelled.

**Proof:** `[MOCK] redirect to unapproved host rejected — second request never made` — the test
counts requests to the forbidden host and asserts **0**.

### D2 — ambientCG's official CDN was blocked once validation became strict
**Found during hardening:** `https://ambientcg.com/get?file=…` returns **302** to
`acg-download.struffelproductions.com`, which serves `application/zip` directly. With strict
validation this legitimate download failed (2 test failures on the first hardened run).

**Fix:** a two-tier allow-list. Initial URLs must be `ambientcg.com` / `www.ambientcg.com`;
the CDN host is permitted **only as a redirect target**. It is never accepted as an initial URL —
proved by a dedicated test.

```js
const ALLOWED_DOWNLOAD_HOSTS = ['ambientcg.com', 'www.ambientcg.com'];
const REDIRECT_DOWNLOAD_HOSTS = [...ALLOWED_DOWNLOAD_HOSTS,
  'acg-download.struffelproductions.com'];  // verified 302 target
```

### D3 — Symlinked provider directory could escape the project
**Found:** containment compared string prefixes on a `path.resolve` result. A symlink placed at
`assets/external/<provider>` (or any ancestor of the destination) would resolve outside the project
while still passing a string-prefix check.

**Fix:** resolve the project root with `realpathSync`, create the provider folder, then verify with
`realpathSync` that the provider folder is still inside the root; walk to the deepest existing
ancestor of the destination and require its real path to be inside the provider folder; and
**re-verify the parent immediately before the rename** (`verifyParentStillContained`) to close the
TOCTOU window.

**Proof:** `[LOCAL] symlink escape rejected — link -> outside dir`. Symlinks work on this FUSE
mount, so this test genuinely executed rather than being skipped.

### D4 — Temporary file names could collide
**Found:** `absDest + '.part.' + process.pid` — two concurrent downloads in one process produce the
same partial path and can corrupt each other.

**Fix:** `absDest + '.part.' + crypto.randomBytes(8).toString('hex')`, opened with flag `wx`
(fail if it exists). Verified by two concurrent downloads to the same destination leaving
`leftovers=0`.

### D5 — Concurrent manifest writes could lose records
**Found:** read-modify-write of `manifest.json` with no coordination. Parallel downloads could drop
entries.

**Fix:** a promise-chain mutex (`withManifestLock`) serialises all manifest mutations, and each
write goes to a random `.tmp` file then `rename` (atomic on this filesystem).

**Proof:** `8 concurrent manifest writes all preserved`.

### D6 — A corrupt manifest was silently replaced
**Found:** the old `catch { /* new manifest */ }` treated *any* read or parse error as "no manifest
yet", so a corrupt file would be overwritten and its history lost.

**Fix:** only `ENOENT` starts a new manifest. Any other error (bad JSON, not an array) raises
`existing manifest.json is unreadable … refusing to overwrite it`.

### D7 — Hash was verified after the rename
**Found:** MD5 was compared *after* `rename`, so on an `overwrite: true` download a mismatch would
delete the freshly written file — and the original had already been replaced.

**Fix:** digest and compare **before** the rename; the existing file is untouched on mismatch.

### D8 — Error-page detection was incomplete
**Found:** only `text/html` and `application/json` (via `startsWith`) were refused. Casing,
parameters or other JSON media types could slip through.

**Fix:** lowercase, then reject if the type starts with `text/html` **or contains** `json`.

### D9 — A malformed `Content-Length` could bypass limits
**Found:** `Number(header || 0)` yielded `NaN` for junk values, and `if (declared && …)` silently
skipped the check.

**Fix:** parse once, accept only finite non-negative numbers, otherwise treat as absent — and
**always** enforce the streamed byte count regardless of any header.

**Proof:** `[MOCK] malformed Content-Length ignored, stream still enforced — header "not-a-number"`.

### D10 — No content-signature validation
**Found:** a server could return arbitrary bytes with an image content-type and they would be saved
as a `.jpg`.

**Fix:** `sniffMagic()` checks the first bytes (JPEG `FF D8 FF`, PNG `89 50 4E 47`, ZIP `50 4B`,
GLB `67 6C 54 46`, OGG, RIFF) and compares against the expected kind derived from the variant or
extension. A mismatch discards the file.

### D11 — Kenney price could not be verified, yet download looked routine
**Found:** the tool accepted any official-looking link; nothing forced the owner to state what the
page actually said about price.

**Fix:** `kenney_download_pack` now **requires** `owner_confirmed_free: true` *and* a non-empty
`price_confirmation` string, both recorded in the manifest. Progress orders stay: `confirm_download`
→ `owner_confirmed_free` → `price_confirmation` → All-in-1 refusal → host validation.

### D12 — A local SHA-256 could be read as provider-verified
**Found:** the record said `hash_verified: false` but nothing named the checksum's origin.

**Fix:** records now carry `checksum_type: "locally_calculated_sha256"` and
`provider_published_hash: null`, with a note stating it is **not** a provider-verified checksum.
Documented in the schema and in the ambientCG skill.

### D13 — Project-root detection relied on cwd
**Found:** candidates were `explicit → env → cwd → __dirname`. Under a plugin host the cwd is not
guaranteed to be the project.

**Fix:** added `HARNESS_PROJECT_ROOT` and `HARNESS_WORKSPACE`, and required the marker to be a
**regular file** (`statSync().isFile()`). Explicit `project_root` is tested against the real path.

### D14 — Guard code was untestable
**Found:** `main()` ran unconditionally on load, so nothing could be imported for testing.

**Fix:** `main()` is now guarded by `require.main === module`, and the module exports
`_internals`. Production behaviour under the host is unchanged (`node server.js` still runs
`main()`); tests can exercise the real functions with an injected `fetchImpl` instead of a copy.

## 2. Behaviour intentionally preserved

- Tool names and argument schemas (except the two additive Kenney confirmations).
- Provider integrations and API endpoints.
- `assets/external/<provider>/` destinations and per-provider `manifest.json`.
- 100 MiB per-file / 250 MiB per-run caps; a larger `max_bytes` is **rejected, not clamped**.
- No-overwrite default; `overwrite: true` required to replace.
- `.part` + atomic rename; no partial file survives a failure.
- No npm dependencies; Node built-ins + global `fetch` only.
- stdout carries JSON-RPC only; diagnostics on stderr.

## 3. Test classification

Nothing is conflated. Each check in `test-results.json` is tagged:

| Tag | Meaning | Count |
| --- | --- | --- |
| `MOCK` | injected `fetchImpl`, no network | 20 |
| `LOCAL` | real filesystem in a throwaway sandbox | **15** |
| `PROC` | real server process over stdio | 4 |
| **Sum** | | **39** |

Reconciled against `test-results-hardening.json` by grouping on the `kind` field of each record:
`{MOCK: 20, LOCAL: 15, PROC: 4}` = **39**, matching the 39 checks run. An earlier draft of this
report printed `LOCAL: 14`, which did not sum to 39; the tag counts were re-derived from the result
file and corrected here. **No test result was altered** — only the arithmetic in the summary.

(For reference, the 39 break down by section as: url 8, redirect 5, content 4, limits 4,
containment 8, manifest 3, root 3, protocol 4.)
| — (MCP suite) | real provider API / real download | 31 |
| `BLOCKED` | refused by upstream policy | 1 |

Mocked checks prove the guard logic; the MCP suite proves the live integration and the real
downloads. They are reported separately and never merged into a single "all passed" claim.

## 4. Real download evidence (re-run after hardening)

| Provider | File | Bytes | Hash | Status |
| --- | --- | --- | --- | --- |
| Poly Haven | `yellow_plaster_02_Diffuse_1k.jpg` | 647,343 | MD5 `633b0c9f…` matched API | `hash_verified: true` |
| ambientCG | `Wood099_1K-JPG.zip` | 2,906,408 | SHA-256 `0079225a…` | locally calculated only |
| Kenney | — | — | — | **BLOCKED BY POLICY** |

ambientCG's download traversed `302 → acg-download.struffelproductions.com` and passed ZIP
signature validation. Poly Haven's passed JPEG signature validation.

## 5. Remaining limitations (honest)

1. **Kenney pack download is not exercised.** No official link can be obtained without fetching
   `/assets/`, which `robots.txt` disallows. The downloader and its guards are implemented and
   proven by rejection tests, but a successful Kenney download has **not** been performed.
   Documented as *manual official-link handoff required*.
2. **No AndroidHarness host execution test.** The servers were launched by `node`, not by the
   plugin runtime. Installation and MCP approval are owner actions and were not performed.
3. **Per-run cap is per server process**, not per calendar period. Restarting a server resets it.
4. **Redirect limit is 3 hops**, a deliberate choice — not a provider requirement.
5. **ambientCG ZIPs are not extracted** during download by design; extraction is a separate
   supervised step.
6. **Poly Haven CDN hosts are static** in the allow-list. If Poly Haven changes hosts the download
   will fail closed (rejected), not silently follow.

## 6. Reproduce

```bash
cd tooling/androidharness-plugins
node test-mcp.js all        # protocol + live providers + real downloads
node test-hardening.js      # guard suite, sandboxed
python3 package.py          # validate + rebuild all four ZIPs, verify parity
```

`test-hardening.js` writes `test-results-hardening.json`; the merged evidence lives in
`test-results.json`.
