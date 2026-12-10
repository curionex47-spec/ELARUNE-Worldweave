---
name: polyhaven-assets
description: >
  Operate the Poly Haven connector for the ELARUNE: THE WORLDWEAVE Godot project: search the official
  CC0 catalogue, read metadata, choose a mobile-appropriate file variant, download it with
  explicit confirmation, verify the provider MD5, and record provenance. Use when a scene needs
  ground-truth materials (timber, bark, rock, moss, soil, gravel, water), an HDRI for sky
  lighting, or a reference model. Covers the required "Powered by Poly Haven" API credit. Not
  for bulk mirroring, not for guessing variants, and not for photoreal props that fight the
  Storybook Voxel Realism look.
---

# Poly Haven connector — operating skill

**Requires the `himesh-polyhaven-assets` connector plugin** to be installed, enabled, and its
MCP server approved. If the `polyhaven_*` tools are absent, this skill's procedures cannot run —
see *Missing connector* at the end.

## 1. Purpose

Poly Haven publishes CC0 HDRIs, PBR textures and models through a free, documented API
(<https://api.polyhaven.com>, terms <https://polyhaven.com/our-api>). The connector wraps it in
five MCP tools that keep downloads inside `assets/external/polyhaven/`, enforce size caps, verify
MD5 against the API, and append a provenance record.

## 2. When to use

Use it when:

- a material needs believable real-world surface response (weathered timber, stone, ground, water);
- a scene needs environmental lighting from an HDRI;
- a model is needed as reference or a placeholder before stylised art exists.

Do **not** use it to bulk-collect materials, to pull 4K/8K "just in case", or to import photoreal
furniture into the voxel-styled world without a conversion plan.

## 3. Prerequisites

| Requirement | Check |
| --- | --- |
| Connector installed & enabled | `polyhaven_*` tools appear in the tool list |
| Project root discoverable | `project.godot` at the project root, or pass `project_root` |
| Network | `api.polyhaven.com` and `dl.polyhaven.org` reachable |
| Disk | 100 MiB free minimum; per-run cap is 250 MiB |

## 4. Tool reference (exact names and arguments)

### `polyhaven_search_assets`
Read-only. Searches the catalogue.

```json
{ "query": "moss", "type": "textures", "category": "vegetation",
  "limit": 10, "offset": 0 }
```

- `type`: `textures` | `hdris` | `models` (default `textures`)
- `category`: exact category id, e.g. `wood`, `rocks`, `vegetation`
- `limit` 1–50 (default 10), `offset` for paging

Returns `{ provider, type, total_matches, returned, offset, assets[] }`, each asset with `id`,
`name`, `categories`, `tags`, `authors`, `max_resolution`, `thumbnail_url`, `description`,
`license`.

### `polyhaven_get_asset`
```json
{ "asset_id": "yellow_plaster_02" }
```
Returns full catalogue metadata for that id. Fails if the id does not exist.

### `polyhaven_get_download_options`
```json
{ "asset_id": "yellow_plaster_02", "resolution": "1k", "file_kind": "Diffuse" }
```
Both filters are optional. Returns `variants[]` with `file_kind`, `resolution`, `format`, `size`,
`md5`, `url`. **Never invent a variant** — read them from here.

### `polyhaven_download_asset`
```json
{ "asset_id": "yellow_plaster_02",
  "file_kind": "Diffuse", "resolution": "1k", "format": "jpg",
  "destination": "textures/plaster/yellow_plaster_02_diff_1k.jpg",
  "confirm_download": true,
  "intended_use": "village wall base plaster" }
```
- All five of `asset_id`, `file_kind`, `resolution`, `format`, `destination` are **required**, plus
  `confirm_download: true`.
- Optional: `max_bytes` (≤ 104857600, rejected if higher, not clamped), `overwrite` (default
  false), `intended_use`, `project_root`.

Returns `{ ok, local_path, bytes, md5, hash_verified, manifest, run_bytes_used }`.

### `polyhaven_list_categories`
```json
{ "type": "textures" }
```
Returns `categories[]` of `{ id, label, count }`.

## 5. Safety rules

1. **Never download without `confirm_download: true`.** The server refuses otherwise.
2. **Only official hosts.** `dl.polyhaven.org` / `polyhaven.com`. Redirects to any other host are
   rejected before the next request is made.
3. **Only inside the project.** Destinations must be relative; `../`, absolute paths and symlink
   escapes are rejected. Everything lands under `assets/external/polyhaven/`.
4. **Respect the caps.** 100 MiB per file, 250 MiB per run.
5. **Do not retry a failing download in a loop.** One retry max, then report.
6. **Never bulk-download.** This is a targeted pipeline, not a mirror.
7. **Never treat a partial file as an asset.** The server writes `.part` files and renames only
   after validation; a failure leaves nothing behind.

## 6. Procedure

1. **Search** with a concrete intent, not a vibe: `query: "weathered oak"`, `category: "wood"`.
2. **Shortlist 2–3** by reading `name`, `categories` and `description` from search output.
3. **Confirm metadata** with `polyhaven_get_asset` for each shortlisted id.
4. **List variants** with `polyhaven_get_download_options`.
5. **Choose deliberately** (see §7). Record which `file_kind`s you will actually need.
6. **Ask the owner** if this asset is going into the shipped game (style + licensing decision).
7. **Download** each needed map with `confirm_download: true` and a meaningful `destination`.
8. **Verify**: check `hash_verified === true` and the returned `bytes` look sane.
9. **Record intent**: the manifest already captures the download; update `intended_use` next time.
10. **Review visually in Godot** before importing into a scene.

## 7. Choosing a mobile-friendly variant

| Need | Choose |
| --- | --- |
| Default material | `1k` |
| Hero material seen up close | `2k` |
| Anything else | **not 4k/8k** |

Map set guidance:
- Diffuse/colour: `Diffuse` (jpg is fine and much smaller)
- Normal: `nor_gl` for Godot/OpenGL (use `nor_dx` only for DirectX targets)
- Roughness: `Rough`
- AO / packed: `arm` or `AO` when the shader uses one
- Displacement: only when geometry displacement is actually planned

Downloading all 10 fkinds at 8k is the single most common way to wreck a mobile project. A 1k
diffuse is typically well under 1 MiB; an 8k variant can be 37 MiB.

## 8. Worked example

```
polyhaven_search_assets   {"query":"moss","type":"textures","limit":5}
   -> assets[0].id = "forest_ground_04"
polyhaven_get_asset       {"asset_id":"forest_ground_04"}
polyhaven_get_download_options {"asset_id":"forest_ground_04","resolution":"1k"}
   -> variants: Diffuse/jpg, nor_gl/jpg, Rough/jpg, ...
polyhaven_download_asset  {"asset_id":"forest_ground_04","file_kind":"Diffuse",
                           "resolution":"1k","format":"jpg",
                           "destination":"textures/ground/forest_ground_04_diff_1k.jpg",
                           "confirm_download":true,
                           "intended_use":"forest floor material"}
   -> {"ok":true,"bytes":647343,"hash_verified":true,...}
```

Manifest entry appears at `assets/external/polyhaven/manifest.json` with provider, asset id,
source page, API reference, download URL, UTC timestamp, licence, bytes, expected/actual MD5,
`hash_verified`, local path, `import_status: "pending"`, intended use.

## 9. Expected outputs

- Search: 10 or fewer assets, each with an id you can feed to the next tool.
- Options: a flat list — treat it as the only source of truth for what exists.
- Download: `ok: true`, a `local_path` inside the provider folder, and `hash_verified: true`
  whenever the API published an MD5.

## 10. Failure handling

| Failure | Meaning | Response |
| --- | --- | --- |
| `host not allowed` | redirect left the provider | Stop. Report the URL. Never bypass. |
| `max_bytes … rejected, not clamped` | asked for > 100 MiB | Lower the cap or pick a smaller variant |
| `destination escapes` | traversal/absolute/symlink attempt | Use a plain relative path |
| `destination already exists` | no-overwrite default | Confirm with the owner, then `overwrite: true` |
| `hash mismatch` | corrupt or wrong file | Do not retry blindly; try once, then report |
| `content signature mismatch` | served HTML/JSON or wrong format | Stop; the variant or host is wrong |
| `per-run 250 MiB cap reached` | server budget spent | Restart the server; do not work around it |

## 11. Licensing and provenance

- **Assets are CC0** — commercial use allowed, attribution not required.
- **The live API requires a visible credit: "Powered by Poly Haven".** It must appear in the game's
  credits, not merely in a README. Treat a missing credit as a release blocker.
- Keep the manifest records; they are the audit trail at release time.
- Do not relicense CC0 files as your own; do not imply Poly Haven endorses the game.

## 12. Verification checklist

- [ ] Asset id came from a search, not memory
- [ ] Variant came from `get_download_options`, not guesswork
- [ ] Resolution is 1k/2k with a stated reason for anything larger
- [ ] Only the maps the material needs were downloaded
- [ ] `hash_verified` is true (or the absence of a provider hash is understood)
- [ ] `local_path` is inside `assets/external/polyhaven/`
- [ ] Manifest record exists and `intended_use` is meaningful
- [ ] "Powered by Poly Haven" is on the credits list

## 13. Missing connector

If `polyhaven_*` tools are unavailable, the `himesh-polyhaven-assets` plugin is not installed,
enabled or approved. Do not fabricate results and do not fall back to scraping. Ask the owner to
install and approve it (Settings → Coding → Plugins, project scope, then approve
`node {plugin:root}/server.js`), or proceed with the manual handoff: browse
<https://polyhaven.com> in a browser, download by hand into `assets/external/polyhaven/`, and
record the provenance by hand.

## 14. Related skills

- `ambientcg-assets` — tiling PBR sets where a full map stack is needed
- `kenney-assets` — stylised low-poly props that fit the voxel look better than photoreal scans
- `asset-library-workflow` — the full end-to-end pipeline and style/performance rules
