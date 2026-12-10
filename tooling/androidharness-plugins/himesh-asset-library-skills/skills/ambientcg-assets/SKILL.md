---
name: ambientcg-assets
description: >
  Operate the ambientCG connector for the ELARUNE: THE WORLDWEAVE Godot project: search the official CC0
  catalogue, read metadata, browse categories and collections, pick a documented file variant,
  download it with confirmation, and record provenance with a locally calculated SHA-256. Use
  when a surface needs a complete tiling PBR set (colour, normal, roughness, AO, metalness), when
  a correct map-channel assignment matters, or when a project needs asset discovery by category.
  Covers safe archive handling and the distinction between a local checksum and a provider-published
  one. Not for paid early-access tiers, not for auto-extracting archives on download, and not for
  bulk mirroring.
---

# ambientCG connector — operating skill

**Requires the `himesh-ambientcg-assets` connector plugin** to be installed, enabled and approved.
Without it the `ambientcg_*` tools do not exist — see §13.

## 1. Purpose

ambientCG exposes a documented v3 API (<https://docs.ambientcg.com/api/v3/>) over CC0 materials,
HDRIs, decals, atlases and models. The connector provides six tools that search, describe and
download — always into `assets/external/ambientcg/`, always size-capped, always recorded.

## 2. When to use

Use it when:

- a surface needs a full, consistent PBR set rather than a single map;
- you need a tiling material at a known physical scale (wood, plaster, stone, fabric, ground);
- you want discovery by category or curated collection;
- you need correct normal / roughness / metalness separation.

Avoid it for stylised props that Kenney does better, and for anything photoreal that will fight
the Storybook Voxel Realism art direction without a conversion plan.

## 3. Prerequisites

| Requirement | Check |
| --- | --- |
| Connector installed & enabled | `ambientcg_*` tools appear in the tool list |
| Project root discoverable | `project.godot` present, or pass `project_root` |
| Network | `ambientCG.com` reachable |
| Disk | 100 MiB minimum; per-run cap 250 MiB |

## 4. Tool reference (exact names and arguments)

### `ambientcg_search_assets`
```json
{ "q": "wood", "type": "material", "limit": 10, "offset": 0,
  "include_downloads": false, "include_previews": false }
```
- `q` free text; `type` one of `material`, `hdri`, `substance`, `decal`, `atlas`, `3d-model`,
  `plain-image`, `brush`, `terrain`, `hdri-element`
- `sort` is passed through to the API (e.g. `Latest`)
- `include_downloads` / `include_previews` enlarge the response

Returns `{ query_url, total_results, returned, next_page, assets[] }` with `id`, `title`, `tags`,
`source_page`, and optional `downloads[]` / `previews`.

### `ambientcg_get_asset`
```json
{ "asset_id": "Wood099" }
```
Returns one asset with title, tags, previews and downloads.

### `ambientcg_get_download_options`
```json
{ "asset_id": "Wood099", "resolution": "1K", "format": "JPG" }
```
Filters are optional substring matches. Returns `variants[]` of
`{ attributes, extension, size, url }` — e.g. `"1K-JPG"`.

### `ambientcg_download_asset`
```json
{ "asset_id": "Wood099", "attributes": "1K-JPG",
  "destination": "materials/Wood099/Wood099_1K-JPG.zip",
  "confirm_download": true,
  "intended_use": "village timber beams" }
```
Required: `asset_id`, `attributes`, `destination`, `confirm_download: true`.
Optional: `max_bytes` (≤ 104857600, rejected above), `overwrite`, `intended_use`, `project_root`.

Returns `{ ok, local_path, bytes, sha256, hash_verified: false, manifest, run_bytes_used }`.

### `ambientcg_list_categories`
No arguments. Returns `{ count, categories[] }` with `id`, `title`, `type`, `numberOfAssets`.

### `ambientcg_list_collections`
```json
{ "limit": 25 }
```
Returns curated collections with `numberOfAssets`.

## 5. API facts that prevent wrong answers

- `GET /assets` returns `{ totalResults, nextPageHttp, currentPageHttp, previousPageHttp, assets }`.
  Paginate with `offset`; there are no page numbers.
- `include` accepts **only** `title`, `tags`, `previews`, `downloads`. Unknown values such as
  `all`, `description`, `creator` are ignored.
- Without `include`, each asset is just `{ "id": ... }`. That is expected — not a bug.
- `/collections` returns an **object** keyed `"0"`, `"1"`, … — the connector converts it.
- Download URLs are `https://ambientcg.com/get?file=….zip` and issue a **302** to
  `acg-download.struffelproductions.com` (ambientCG's own CDN). The connector allows that host
  **only as a redirect target**, never as an initial URL.

## 6. Safety rules

1. `confirm_download: true` is mandatory; without it the server refuses.
2. Only `ambientcg.com` may be requested initially; redirects are validated hop by hop against a
   strict allow-list, and loops or over-long chains are rejected.
3. Destinations are relative, inside `assets/external/ambientcg/`. `../`, absolute paths and
   symlink escapes are rejected, and the parent is re-checked immediately before the rename.
4. Signature check: a `.zip` download must actually begin with the ZIP magic bytes. HTML or JSON
   error pages are refused.
5. 100 MiB per file, 250 MiB per run, enforced on the streamed byte count — not just on
   `Content-Length`.
6. **Archives are never extracted during download.** Extraction is a separate, supervised step.
7. Never execute anything from a downloaded archive.

## 7. Procedure

1. **Discover** — `ambientcg_search_assets` (optionally by `type` + category browsing via
   `ambientcg_list_categories`).
2. **Shortlist** 2–3 ids.
3. **Read metadata** — `ambientcg_get_asset`.
4. **List variants** — `ambientcg_get_download_options`.
5. **Choose ONE variant** — a single `attributes` string such as `1K-JPG`.
6. **Confirm with the owner** before pulling anything into the shipped game.
7. **Download** with `confirm_download: true`.
8. **Verify** — check `bytes`, `sha256`, and that the file begins with `PK`.
9. **Extract safely** — separate step, staging directory, inspect entries first (§8).
10. **Import in Godot** and assign maps to the correct slots (§9).

## 8. Safe archive handling

Downloaded `.zip` files are untrusted input, even from a reputable source.

1. Inspect before extracting: list entries and reject any absolute path, `..` segment, symlink or
   device entry.
2. Extract into a **staging** directory under `assets/external/ambientcg/_staging/`, never
   directly into the Godot asset tree.
3. Keep the original archive; it is the provenance artifact.
4. Copy only the needed maps into the final Godot folder.
5. Never execute, never run installers, never "open" a file from the archive.
6. If an entry looks suspicious, delete the staging output and re-download rather than guess.

## 9. Map channel correctness

| Map in archive | Godot slot |
| --- | --- |
| Colour / Diffuse / Albedo | `albedo_texture` |
| Normal (GL) | `normal_texture`, `normal_enabled = true` |
| Roughness | `roughness_texture` (R channel) |
| Metalness | `metallic_texture` (B channel) |
| AO | occlusion (R channel, often packed in ORM) |
| Displacement / Height | not a base-material input; use only for terrain/parallax |

Feeding a grayscale roughness or AO map into the base-colour slot is the most common silent
quality bug. Check every slot after import.

## 10. Worked example

```
ambientcg_search_assets      {"q":"wood","limit":5}
   -> assets[0].id = "Wood099", total_results = 334
ambientcg_get_asset          {"asset_id":"Wood099"}          -> "Wood 099"
ambientcg_get_download_options {"asset_id":"Wood099","resolution":"1K"}
   -> [{"attributes":"1K-JPG","extension":"zip","size":2906408,
        "url":"https://ambientcg.com/get?file=Wood099_1K-JPG.zip"}, ...]
ambientcg_download_asset     {"asset_id":"Wood099","attributes":"1K-JPG",
                              "destination":"materials/Wood099/Wood099_1K-JPG.zip",
                              "confirm_download":true,
                              "intended_use":"village timber beams"}
   -> {"ok":true,"bytes":2906408,"sha256":"0079225a…","hash_verified":false}
```

## 11. Checksums — read this carefully

ambientCG's public API **does not publish per-file hashes**. The connector therefore:

- computes a SHA-256 of the bytes it wrote,
- records it as `checksum_type: "locally_calculated_sha256"`,
- records `provider_published_hash: null`,
- sets `hash_verified: false`.

**A locally calculated SHA-256 is not a provider-published checksum.** It proves the file you have
now matches the file you recorded then — it does not prove authenticity against the publisher.
Never describe it as "verified by ambientCG".

## 12. Failure handling

| Failure | Meaning | Response |
| --- | --- | --- |
| `host not allowed` | redirect to an unlisted host | Stop and report; do not bypass |
| `content signature mismatch` | expected ZIP, got something else | Wrong variant or error page; stop |
| `refused: … instead of a binary asset` | HTML/JSON served | Likely a gate or error; report |
| `max_bytes … rejected, not clamped` | > 100 MiB requested | Choose a smaller variant |
| `destination already exists` | no-overwrite default | Confirm, then `overwrite: true` |
| `per-run 250 MiB cap` | budget spent | Restart server; no workaround |

## 13. Missing connector

If `ambientcg_*` tools are absent, the connector plugin is not installed/enabled/approved. Do not
invent tool output. Ask the owner to install it (Settings → Coding → Plugins, project scope, then
approve `node {plugin:root}/server.js`), or hand off: browse
<https://ambientcg.com>, download by hand into `assets/external/ambientcg/`, and record the
provenance manually (asset id, URL, date, licence, size, SHA-256).

## 14. Licensing

- ambientCG assets are **CC0**. Attribution is appreciated but not required.
- Verify the current statement at <https://ambientcg.com/license> before shipping.
- A Patreon token only unlocks early access. **Never ask the owner to pay**, and never treat
  metadata access as file entitlement.
- Keep the manifest record with the asset; preserve the archive.

## 15. Verification checklist

- [ ] `asset_id` and `attributes` came from the API, not memory
- [ ] Resolution is 1K/2K with a reason for anything larger
- [ ] `local_path` is inside `assets/external/ambientcg/`
- [ ] File begins with `PK` and `bytes` matches the API's stated size
- [ ] `hash_verified` is `false` and is described as *locally calculated*, not provider-verified
- [ ] Archive extracted in staging, entries inspected, nothing executed
- [ ] Maps assigned to the correct Godot slots
- [ ] Manifest record present with meaningful `intended_use`

## 16. Related skills

- `polyhaven-assets` — single-map and HDRI needs
- `kenney-assets` — stylised props and kits
- `asset-library-workflow` — full pipeline, style rules and performance budgets
