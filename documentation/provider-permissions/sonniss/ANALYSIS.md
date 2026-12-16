# Sonniss — Policy Evidence, Permissions Matrix, Integration Proposal

**Policy checked:** 2026-12-11 (local) / 2026-12-10T21:31Z
**Status:** `not_sent` · **Granted scope:** none · **Implemented:** nothing

---

## 1. What was checked, and what it said

### 1.1 Terms of Service v2.0 — the decisive document

`https://sonniss.com/terms/`, **Version 2.0, effective 6 September 2026**. Exact wording, retrieved 2026-12-11:

> "We reserve our rights, including the database right in our catalogue, against text and data mining, and we make that reservation expressly for the purposes of **Article 4(3) of Directive (EU) 2019/790** and anything equivalent to it."

> "We keep a record of downloads on every order. If we see something that looks like link sharing, **bulk harvesting or automated access**, we may look into it, and suspend access while we do."

This is an explicit, statutory TDM opt-out. It is stronger than a robots directive because it names the provision and it is not limited to crawlers.

### 1.2 GDC Bundle EULA v2.0 — the licence for the free audio

`https://sonniss.com/gdc-bundle-license/`, **Version 2.0, effective 27 August 2026**. Retrieved 2026-12-11. Grant: worldwide, non-exclusive, royalty-free; unlimited projects for life; personal and commercial; modification allowed; **no attribution required**; synchronisation in games/film/TV/podcasts/apps; finished projects may be published and sold; files may be shared with team members working on the project; **seeding official Sonniss torrents is permitted**.

Restrictions (summary): no claiming authorship; no selling the effects "as they come"; no supplying them **as sound effects** to anyone, alone or inside a library, sample pack, asset pack, template or SDK; re-designed sounds remain licensed material under the same agreement; **no use to train, develop or enhance AI technologies, including sound-generation systems**.

### 1.3 `robots.txt` — permissive, and that is a trap for the careless

`https://sonniss.com/robots.txt` does **not** disallow general crawling; it blocks only query-string/faceted paths (`/category/?`, `/?add-to-cart=`, `/vendors/?`, etc.) and sets a crawl-delay for AhrefsBot.

**This is exactly the case the brief warns about.** Robots permits most paths, so a naive crawler would see a green light. The ToS is the binding restriction, and it explicitly reserves TDM. Technical permissiveness is not permission.

### 1.4 Scale

Five parts, 7.47 GB+ total, 347+ files. Far beyond the connector's unchanged 100 MiB per-file / 250 MiB per-process caps. Any automated route needs a separately reviewed design (see `LARGE-FILE-DESIGN.md`), not a quiet cap increase.

---

## 2. The nine permissions we need

| # | Permission | Current answer | Can we proceed? |
|---|---|---|---|
| 1 | Catalogue discovery / API access | ToS reserves TDM; no API | **No** |
| 2 | Official direct-download or approved access | Five URLs published, but automation not granted | **Blocked** — written answer needed |
| 3 | Per-part licence verification | EULA v2.0 published and citable | **Yes** — reading a public licence is not mining |
| 4 | Owner-operated automated download | Not granted | **Blocked** |
| 5 | Rate limits / concurrency | Unknown | **Blocked** |
| 6 | Local caching for this project | Private copies are what the EULA grants | **Yes** |
| 7 | Safe extraction + import | Local operation, our own rules | **Yes** — see design doc |
| 8 | Attribution | Not required by EULA | **Yes** — we will credit anyway |
| 9 | Ongoing vs per-part permission | Unknown | **Pending** |

**Effective position:** zero network automation. Current tools handle only what happens *after* a human downloads: record a part (verifies it is a real ZIP, computes bytes + SHA-256), record extracted files, list local assets.

---

## 3. Integration proposal — dormant until granted

### 3.1 If permission is granted (full or partial)

```
sonniss_download_part(part_number, confirm_download: true,
                      expected_bytes, wifi_only: true,
                      resume: true, destination)
```

Behaviour, gated on a granted permission record:

- only the five official URLs from the published part list; no other host, ever
- one part at a time; the tool refuses a second concurrent part
- `Range` requests to resume; on any non-2xx/206 response it stops rather than retrying blindly
- free-space pre-check against announced content length × 1.2
- Wi-Fi-only default on metered connections
- `.part` file, then hash, then atomic rename
- manifest append only after hash verification

### 3.2 If permission is granted narrowly (likely: "download manually")

No change to runtime behaviour. The most valuable permitted improvement remains **post-download**: a `sonniss_extract_part` tool that safely extracts an already-present, already-recorded ZIP after explicit confirmation. That is local-only, needs no network, and is described in `LARGE-FILE-DESIGN.md` §5.

### 3.3 Fail-closed default

`sonniss_download_part` must check the tracker before any socket opens. If `status != granted` for `automated_bundle_transfer`, it refuses with the tracker path and the missing permission named. It must never fall back to "looks like it worked".

---

## 4. What will never be built, regardless of permission

- Any use of Sonniss audio for AI training, transcription, embedding or recognition.
- Redistribution of the effects as sound effects, or as a library/pack/SDK.
- Third-party mirrors or unofficial torrents.
- Committing archives or raw audio to a public repository.
- A crawler of the catalogue, previews or metadata.

---

## 5. Response status

| Field | Value |
|---|---|
| Sent on | — |
| Reply received | none |
| Granted scope | none |
| Evidence file | none |
| Next action | owner decides whether to send |
