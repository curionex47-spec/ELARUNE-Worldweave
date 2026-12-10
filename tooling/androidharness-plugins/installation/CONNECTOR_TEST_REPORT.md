> ## ⚠ SUPERSEDED — PRE-HARDENING BASELINE
>
> **This report describes the ORIGINAL, PRE-HARDENING connector implementation and is kept for
> historical comparison only. Do not treat its figures as current.**
>
> The connectors were subsequently hardened (manual redirect validation, symlink/TOCTOU containment,
> signature checking, streamed size enforcement, manifest locking, checksum honesty). Its results
> were re-run and are now recorded in:
>
> - `test-results.json` — the consolidated machine-readable evidence (70 checks)
> - `installation/CONNECTOR_HARDENING_REPORT.md` — current hardening report
>
> Where this file and the current report differ, **the current report wins**.
> Retained because it is the honest baseline: it documents what was true before the hardening,
> including that write access and downloads had only just been proven.

# Connector Test Report — pre-hardening baseline

**Date:** 2026-12-10 (superseded)
**Project:** `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot`
**Node:** v26.4.0 · **Runner:** `tooling/androidharness-plugins/test-mcp.js`
**Command:** `node test-mcp.js all`
**Totals:** **29 passed, 0 failed, 1 blocked by policy** (30 checks)

Every check below ran live. Nothing is mocked, and no result is inferred from a manifest.

## Summary table

| Provider | Bundle created | Installed | MCP running | Search tested | Metadata tested | Download tested | License verified | Remaining limitation |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Poly Haven | Yes (folder + ZIP) | **No** — owner approval pending | Yes — handshake passed under `node` | Pass (live API, 3 hits) | Pass (`yellow_plaster_02`, 96 variants) | **Pass** — 647,343 B, MD5 matched API | Yes — CC0 assets + API credit recorded | Not installed; API requires "Powered by Poly Haven" credit |
| ambientCG | Yes (folder + ZIP) | **No** — owner approval pending | Yes — handshake passed under `node` | Pass (live API, 334 total) | Pass (`Wood099`, 8 variants) | **Pass** — 2,906,408 B zip | Yes — CC0; licence page referenced | Not installed; API publishes no per-file hash |
| Kenney | Yes (folder + ZIP) | **No** — owner approval pending | Yes — handshake passed under `node` | Pass — official URL returned (no scrape) | Pass — honest handoff record | **Blocked by policy** | Yes — CC0, per-pack note recorded | No public API; robots.txt forbids `/assets/`, so pack download needs a manual official link |

## Protocol conformance (all three)

- `initialize` handshake returns `protocolVersion`, `capabilities.tools`, `serverInfo.name`.
- `notifications/initialized` accepted without a response.
- `tools/list` returns only provider-prefixed tool names (5 / 6 / 5).
- `tools/call` returns `content[0].type = "text"` with JSON, and `isError: true` on failure.
- Unknown methods return `-32601`; malformed JSON returns `-32700`.
- stdout carries JSON-RPC only; diagnostics go to stderr (verified: no non-JSON lines appeared).

## Poly Haven — 10/10

| Check | Result |
| --- | --- |
| initialize handshake | PASS — `2024-11-05` |
| tools/list (5 prefixed tools) | PASS |
| search (live API) | PASS — 3 hits, first `yellow_plaster_02` |
| metadata lookup | PASS — "Yellow Plaster 02" |
| download options | PASS — 96 variants |
| path traversal `../../..` rejected | PASS |
| missing `confirm_download` rejected | PASS |
| confirmed download | PASS — 647,343 B |
| MD5 verified against API | PASS — `633b0c9fb1c6511fb20444278c9a4666` |
| provenance manifest written | PASS |

Downloaded: `assets/external/polyhaven/textures/yellow_plaster_02/yellow_plaster_02_Diffuse_1k.jpg`

## ambientCG — 11/11

| Check | Result |
| --- | --- |
| initialize handshake | PASS |
| tools/list (6 prefixed tools) | PASS |
| search (live API) | PASS — 3 hits, total 334, first `Wood099` |
| metadata lookup | PASS — "Wood 099" |
| download options | PASS — 8 variants |
| path traversal `../` rejected | PASS |
| confirmed download | PASS — 2,906,408 B |
| SHA-256 recorded | PASS — `0079225aac7c93679f1a263a79f1d698c15069cea6e5898a262a489083eb7558` |
| categories endpoint | PASS — 224 categories |
| collections endpoint | PASS — 15 collections |
| provenance manifest written | PASS |

Downloaded: `assets/external/ambientcg/materials/Wood099/Wood099_1K-JPG.zip`

## Kenney — 8 passed, 1 blocked by policy

| Check | Result |
| --- | --- |
| initialize handshake | PASS |
| tools/list (5 prefixed tools) | PASS |
| catalogue discovery returns official URL | PASS — `https://kenney.nl/assets` |
| pack details handoff (unfetched) | PASS — `fetched: false` |
| download-link tool refuses to scrape | PASS — `manual_official_link_handoff_required` |
| non-kenney host rejected | PASS — `example.com` refused |
| paid All-in-1 bundle refused | PASS |
| licence/provenance record written | PASS |
| **actual pack download** | **BLOCKED BY POLICY** |

**Why blocked, precisely:** Kenney has no public API, and `kenney.nl/robots.txt` disallows
`/assets/`, `/downloads/` and `/files/` for `User-agent: *`. Obtaining a pack page (and therefore a
download link) automatically would break those terms. The plugin therefore does not scrape, and no
Kenney file was downloaded. Download capability is honestly reported as **manual official-link
handoff required** — the downloader itself is implemented and its guards are proven, but it has not
been exercised against a real Kenney URL.

## Not tested (and why)

| Item | Status |
| --- | --- |
| Plugin installation into AndroidHarness | **Not performed** — requires owner approval in Settings → Coding → Plugins |
| MCP server launched by the AndroidHarness host | **Not performed** — same approval; verified by spawning `node server.js` directly instead |
| Tool invocation through the host's MCP client | Not performed — no plugin is installed yet |

These are owner-gated by design. The bundles are validated and functional, but "installed" and
"running inside the host" are separate facts, and only the first two columns are true here.

## Environment note (worth keeping)

On this Android platform `process.execPath` is `/apex/com.android.runtime/bin/linker64`, **not**
node. Spawning `process.execPath` produces an immediate `EPIPE` because the child is the linker with
no script. The test runner resolves the real binary via `process.argv0`. Any future tooling that
spawns Node on this device must do the same.

## Reproduce

```bash
cd tooling/androidharness-plugins
node test-mcp.js all          # writes test-results.json
node test-mcp.js polyhaven    # or a single provider
```

Note: the harness copies plugins into app-private storage, so the servers under `tooling/` are the
source of truth; the probe tests the same files the host will run.
