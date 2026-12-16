# Sonniss Large-File Acquisition — Secure Streaming, Resumption and Safe Extraction

**Status:** DESIGN ONLY — NOT IMPLEMENTED · **Prepared:** 2026-12-11
**Precondition:** written permission in `../REQUEST-TRACKER.json` (`automated_bundle_transfer: granted`).
**Caps today:** 100 MiB per file / 250 MiB per process — **unchanged and enforced.** This document proposes, it does not authorise.

---

## 1. The problem

The #GameAudioGDC 2026 bundle is **7.47 GB+ across five ZIP parts** — roughly 30× the current per-process cap. On an Android device this is not "a big download"; it is a multi-hour job on a battery-powered radio link that can be interrupted by a tunnel, a lock screen, a thermal throttle or a dead battery.

A naive `fetch()` of a 1.5 GB part fails in four distinct ways: it exhausts memory if buffered, it loses everything on interruption, it can fill the disk mid-write, and it gives the user no honest progress. Each of those is a data-integrity risk, not just an inconvenience.

**This design is deliberately separate from the caps.** Raising a safety limit to fit a file is backwards; the limit exists to catch exactly this situation.

---

## 2. Explicit non-goals

- No automated acquisition until written permission exists.
- No change to the 100 MiB / 250 MiB caps as part of this work.
- No AI analysis of any audio: no transcription, embeddings, classification, recognition.
- No mirror, no unofficial torrent, no resume against a host that is not the official one.
- No background service that downloads while the user is unaware.

---

## 3. Acquisition state machine

```
IDLE
 └─ begin(part, confirm) ──────────────────► PREFLIGHT
PREFLIGHT   free space, Wi-Fi policy, caps, permission record
 ├─ any check fails ───────────────────────► REFUSED   (nothing written)
 └─ all pass ─────────────────────────────► HEAD
HEAD        official URL only; read Content-Length + Accept-Ranges
 ├─ not 200/206, or HTML ──────────────────► REFUSED
 └─ ok ───────────────────────────────────► STREAMING
STREAMING   append to <part>.part, fsync every 8 MiB
 ├─ user pause ────────────────────────────► PAUSED   (file kept, resumable)
 ├─ network error (bounded retry) ─────────► PAUSED
 ├─ disk full · cap breach · bad length ───► ABORTED  (.part kept for inspection)
 └─ complete ──────────────────────────────► VERIFYING
VERIFYING   size, PK signature, CRC of central directory, SHA-256
 ├─ mismatch ──────────────────────────────► QUARANTINED (never renamed)
 └─ ok ───────────────────────────────────► COMPLETE → atomic rename → manifest append
```

Every state transition writes a line to a small local journal, so an interrupted run can be explained afterwards rather than guessed at.

---

## 4. Guards

### 4.1 Preflight (before any socket)

| Guard | Rule |
|---|---|
| Permission | tracker must show `automated_bundle_transfer: granted`; otherwise **REFUSED** |
| Host | exact official URL from the published part list; no substitution, no redirect off-host |
| Free space | `content-length × 1.2` available on the target volume, else refuse |
| Caps | per-file and per-process caps checked against the *reviewed* limits, not silently bypassed |
| Network | metered connection → require `wifi_only: false` to be set explicitly |
| Concurrency | one part at a time; a second request is refused, not queued |
| Battery | below 15 % and not charging → warn, require explicit override |

### 4.2 Streaming

- Write **directly to disk**, never accumulate a part in memory.
- 1 MiB read buffer; `fsync` every 8 MiB so a crash loses at most 8 MiB.
- Compare streamed bytes against `Content-Length` on completion — a short read is an error, not a success.
- **Bounded retries only:** 3 attempts, exponential backoff (2 s, 8 s, 30 s), then PAUSED. No tight loops.
- On `429` or any rate-limit signal: stop immediately, respect the interval, do not retry early.

### 4.3 Resumption

- `Range: bytes=<received>-` on resume; the server must answer `206` with a correct `Content-Range`.
- If the server ignores Range and answers `200`, **do not append** — truncate and restart, because appending would corrupt the archive.
- If the file length on disk already equals the expected length, skip to VERIFYING rather than re-fetching.
- Resume is only offered when `Accept-Ranges: bytes` was observed at HEAD.

### 4.4 Integrity — four independent checks

1. **Size** — exact match against `Content-Length`.
2. **Signature** — first two bytes `PK` (0x50 0x4B). Catches the "HTML error page saved as .zip" failure that has already bitten this project once.
3. **ZIP structure** — parse the End of Central Directory and the central directory; every entry's local header must resolve. A corrupt archive fails here, before extraction.
4. **SHA-256** — computed locally over the finished file and recorded. Sonniss publishes no per-file hash, so this is **provenance evidence, never called provider-verified**.

A failed check **quarantines** the file: `.part` is retained and renamed `<name>.failed-<utc>`, never silently deleted, never renamed to `.zip`.

---

## 5. Safe extraction subsystem

This is the part that can actually damage the machine, so it is specified conservatively.

### 5.1 Hard rules

| Risk | Control |
|---|---|
| Path traversal ("zip slip") | Resolve each entry to a realpath; reject anything whose resolved path is not inside the staging root |
| Absolute paths in entries | Reject entries starting `/`, `\`, or containing a drive letter |
| Symlinks | Reject any entry whose mode marks it a symlink; never follow one |
| Entry explosion | Max 20,000 entries |
| Decompression bomb | Max 4 GiB total uncompressed; max 40:1 per-entry ratio |
| Duplicate names | Refuse on collision rather than overwrite |
| Partial extraction | Write into a fresh staging directory; move into place only after full success |
| Existing destination | Refuse without explicit `overwrite: true` |

### 5.2 Flow

```
sonniss_extract_part(part_number, confirm_extract: true, staging_dir)
  1. locate the recorded part in the manifest (must be recorded first)
  2. re-verify signature + size (do not trust an earlier check)
  3. create a fresh staging directory: gdc2026/staging/part<N>-<utc>/
  4. walk the central directory; validate every entry against §5.1
  5. dry-run first: report counts, names, sizes and any rejected entry
  6. extract (streamed, capped); abort the whole run on the first violation
  7. on success, move selected files into gdc2026/audio/ atomically
  8. append one manifest entry per extracted file, with local SHA-256
```

Step 5 exists so the owner sees what an archive contains before any byte is written — the cheapest possible safety review.

### 5.3 What extraction never does

- Never executes anything from the archive.
- Never reads audio content, never classifies it, never sends it anywhere.
- Never records supplier or category guessed from a filename — those fields come only from the official track list.
- Never marks anything `integrated` — that requires a scene reference and a real check.

---

## 6. Caps — the proposal

**Current:** 100 MiB per file / 250 MiB per process. **These stay until this design is reviewed and authorised.**

If authorised, the proposal is not "raise the caps" but **change their shape**:

| Now | Proposed |
|---|---|
| Per-file 100 MiB | Per-part ≤ 2 GiB, **only** for the five official Sonniss part URLs, **only** with `automated_bundle_transfer: granted` |
| Per-process 250 MiB | Per-session budget set by the owner per run (default 2 GiB), reset only by explicit action |
| Global constant | Provider-scoped override that every other provider cannot reach |

The override is keyed to **provider + exact official URL pattern**, so it cannot be reused for a Poly Haven texture or an arbitrary host. A single global number going up is how a guard stops being a guard.

---

## 7. Failure modes and honest reporting

| Failure | Reported as | Not reported as |
|---|---|---|
| Permission missing | `refused: no_permission` + tracker path | "unavailable" |
| Disk full | `aborted: insufficient_space` with bytes needed | "download failed" |
| Hash mismatch | `quarantined: hash_mismatch` + both hashes | "retry later" |
| Server ignored Range | `restarted: range_unsupported` | "resumed" |
| Rate limited | `paused: rate_limited` + retry-after | "network error" |

An interruption is never reported as success. A completed transfer is never reported as an import.

---

## 8. Open questions for Sonniss

The request asks explicitly about rate, concurrency, resumption and scope. This design cannot be finalised until those answers exist — in particular, `Range` support and any per-IP concurrency limit. Until then it remains a specification.
