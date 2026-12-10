---
name: kenney-assets
description: >
  Operate the Kenney connector for the ELARUNE: THE WORLDWEAVE Godot project through its honest manual
  handoff: the owner browses the official catalogue, confirms an individual free pack and its
  current price/licence on its own page, copies the official download link, and the connector
  downloads it with explicit confirmation and records provenance. Use for stylised low-poly props,
  nature kits, furniture, buildings, UI packs, vehicles and audio. This connector has NO automated
  catalogue search, does NOT scrape Kenney, and CANNOT verify that a pack is free — state that
  plainly rather than implying otherwise. Never invent links, endpoints or pack metadata.
---

# Kenney connector — operating skill

**Requires the `himesh-kenney-assets` connector plugin** to be installed, enabled and approved.
Without it the `kenney_*` tools do not exist — see §12.

## 1. Purpose and the honest limitation

Kenney publishes **no public API** (verified). `https://kenney.nl/robots.txt` disallows `/assets/`,
`/downloads/` and `/files/` for `User-agent: *`, and blocks AI crawlers outright.

Consequences you must never paper over:

| Claim | Truth |
| --- | --- |
| "I searched Kenney" | **False.** `kenney_search_packs` returns official URLs; it sends no request to Kenney. |
| "I verified the pack is free" | **False.** Only the owner, on the official page, can confirm price. |
| "I found the download link" | **False.** Links come from the owner's browser. |
| "Kenney has an API" | **False.** No public API exists. |

What the connector *does* provide: guarded download from an official `kenney.nl` URL the owner
supplied, and licence/provenance recording.

## 2. When to use

Use it for stylised, low-poly content that suits a Storybook Voxel Realism world: nature kits, survival and
village props, furniture, buildings, terrain pieces, lamps, fences, UI packs, simple vehicles,
ambient audio.

Prefer other providers when you need tiling PBR material stacks (ambientCG) or HDRIs/single maps
(Poly Haven).

## 3. Prerequisites

| Requirement | How to satisfy it |
| --- | --- |
| Connector installed & approved | `kenney_*` tools visible |
| A browser | Required — the owner must browse the official catalogue |
| Owner confirmation | `owner_confirmed_free: true` + a `price_confirmation` note |
| Official URL | Must be `https://kenney.nl/...`, copied from the browser |
| Project root | `project.godot` present, or pass `project_root` |

## 4. Tool reference (exact names and arguments)

### `kenney_search_packs`
```json
{ "query": "village props", "category": "3D" }
```
Returns `{ status: "catalogue_discovery_only", catalogue_url, licence_url, robots_url,
browsing_hint, how_to_use[], limitation, results: [] }` — **`results` is always empty by design.**

### `kenney_get_pack_details`
```json
{ "page_url": "https://kenney.nl/assets/<pack-page>",
  "title": "Nature Kit", "licence": "CC0 1.0", "format": "GLB, FBX, OBJ" }
```
Returns `{ status: "manual_verification_required", fetched: false, owner_supplied{…},
checklist_before_download[], next_step }`. It does not fetch the page.

### `kenney_get_download_link`
```json
{ "page_url": "https://kenney.nl/assets/<pack-page>" }
```
Returns `{ status: "manual_official_link_handoff_required", automated_extraction: false,
instructions[], refused_because[] }`.

### `kenney_download_pack`
```json
{ "download_url": "https://kenney.nl/<official-link>",
  "pack_name": "Nature Kit",
  "destination": "packs/nature-kit.zip",
  "confirm_download": true,
  "owner_confirmed_free": true,
  "price_confirmation": "Free — no price shown on the pack page",
  "source_page": "https://kenney.nl/assets/<pack-page>",
  "licence": "CC0 1.0",
  "intended_use": "village vegetation props" }
```
Required: `download_url`, `pack_name`, `destination`, `confirm_download: true`,
`owner_confirmed_free: true`, `price_confirmation` (non-empty).
Optional: `source_page`, `licence`, `max_bytes` (≤ 100 MiB), `overwrite`, `intended_use`,
`project_root`.

Returns `{ ok, local_path, bytes, sha256, manifest, next }`.

### `kenney_record_license`
```json
{ "pack_name": "Nature Kit",
  "page_url": "https://kenney.nl/assets/<pack-page>",
  "licence": "CC0 1.0 Universal",
  "local_path": "assets/external/kenney/packs/nature-kit.zip",
  "notes": "Obtained manually; pack readme preserved." }
```
Writes a provenance record without downloading. Use it when a pack was fetched by hand.

## 5. Hard rules

1. **Never invent a download URL, asset id, pack name or endpoint.** If you do not have a real
   official link, stop and ask.
2. **Never bypass** robots.txt, login, CAPTCHA, rate limits or payment.
3. **Never download the paid All-in-1 bundle** through any supposed free route. The connector
   refuses it by name and URL; do not look for another path.
4. **Never assume a pack is free** because of the brand. `price_confirmation` is the owner's
   statement about what the page said.
5. **Never purchase anything.**
6. **Only `kenney.nl` / `www.kenney.nl`.** Cross-host redirects are rejected.
7. **HTML responses are refused** — a login or paywall page is never saved as a "zip".

## 6. Procedure

1. **Ask the owner** what kind of pack is wanted (e.g. "nature props for a village").
2. **Call `kenney_search_packs`** and give the owner `catalogue_url` and the browsing hint.
3. **Owner browses** <https://kenney.nl/assets>, filters to free packs, opens one individual pack.
4. **Owner reports**: pack title, licence statement, price statement, and the official download URL.
5. **Record details** with `kenney_get_pack_details` (title, licence, format).
6. **Confirm** that it is an individual free pack — not the All-in-1 bundle, not a paid tier.
7. **Download** with all six required arguments.
8. **Verify** `bytes`, `sha256`, and that the file begins with `PK`.
9. **Preserve** the pack's own `license.txt` / readme inside the archive.
10. **Review art style** before importing anything.

## 7. Worked handoff

```
Owner:  "Nature Kit looks free, licence says CC0. Link is https://kenney.nl/<…>.zip"

kenney_get_pack_details  {"page_url":"https://kenney.nl/assets/<pack>",
                          "title":"Nature Kit","licence":"CC0 1.0",
                          "format":"GLB, FBX, OBJ"}
   -> {"status":"manual_verification_required","fetched":false}

kenney_download_pack     {"download_url":"https://kenney.nl/<…>.zip",
                          "pack_name":"Nature Kit",
                          "destination":"packs/nature-kit.zip",
                          "confirm_download":true,
                          "owner_confirmed_free":true,
                          "price_confirmation":"Free — no price shown on the pack page",
                          "source_page":"https://kenney.nl/assets/<pack>",
                          "licence":"CC0 1.0",
                          "intended_use":"village vegetation props"}
   -> {"ok":true,"bytes":…,"sha256":"…"}
```

## 8. Expected outputs

- `kenney_search_packs`: an official URL and empty `results` — this is success, not failure.
- `kenney_get_pack_details`: `fetched: false` and a checklist — also success.
- `kenney_download_pack`: `ok: true` with a path inside `assets/external/kenney/`.

If you catch yourself wanting `results` to be populated, re-read §1.

## 9. Failure handling

| Failure | Meaning | Response |
| --- | --- | --- |
| `owner_confirmed_free must be true` | confirmation omitted | Ask the owner to confirm price on the page |
| `price_confirmation is required` | no statement given | Record what the page actually said |
| `host not allowed` | not a kenney.nl URL | Ask the owner to copy the real link |
| `refused: … HTML page` | login/paywall/error | Stop; do not retry in a loop |
| `refused: the paid All-in-1 bundle` | bundle attempted | Never circumvent — pick an individual pack |
| `content signature mismatch` | expected ZIP, got something else | Wrong link; ask again |
| `destination already exists` | no-overwrite default | Confirm, then `overwrite: true` |

## 10. Licensing

- Kenney game assets are **CC0 / public domain** — commercial use allowed, attribution optional.
- **Read the `license.txt` inside each pack**; pack-specific notices take precedence.
- Never use the Kenney logo as the game's logo, and never imply endorsement.
- Keep the pack's folder structure and licence files intact.
- Records append to `assets/external/kenney/manifest.json` with
  `checksum_type: "locally_calculated_sha256"` and `provider_published_hash: null`.

## 11. Verification checklist

- [ ] Download URL came from the owner, typed/copied from a browser — not constructed
- [ ] The pack is an **individual free pack**, not the All-in-1 bundle
- [ ] `owner_confirmed_free: true` reflects a real check on the official page
- [ ] `price_confirmation` quotes what the page said
- [ ] `source_page` and `licence` recorded
- [ ] File begins with `PK`; `bytes` and `sha256` recorded
- [ ] Pack's own licence/readme files preserved
- [ ] Style reviewed before import

## 12. Missing connector

If `kenney_*` tools are absent, the plugin is not installed/enabled/approved. Do not simulate a
search. Ask the owner to install it (Settings → Coding → Plugins, project scope, then approve
`node {plugin:root}/server.js`). Meanwhile the entire workflow can proceed manually: the owner
downloads the pack into `assets/external/kenney/packs/`, and you record it with
`kenney_record_license` once the tools exist — or by hand in `manifest.json`.

## 13. Related skills

- `polyhaven-assets` — HDRIs and single materials
- `ambientcg-assets` — full PBR material stacks
- `asset-library-workflow` — end-to-end pipeline, style and performance rules
