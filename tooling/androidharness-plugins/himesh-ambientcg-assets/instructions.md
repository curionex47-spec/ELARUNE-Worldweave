# ambientCG Asset Connector — instructions

Live official access to **ambientCG** (CC0 PBR materials, HDRIs, decals, 3D models) through
`ambientCG.com/api/v3`. For the **ELARUNE: THE WORLDWEAVE** Godot 4.7.2 project.

## What it provides

A local MCP server (`himesh-ambientcg`, launched as `node {plugin:root}/server.js`) with six tools:

| Tool | Purpose | Writes files? |
| --- | --- | --- |
| `ambientcg_search_assets` | Search by text, type, sort, with pagination | No |
| `ambientcg_get_asset` | Full metadata for one asset ID | No |
| `ambientcg_get_download_options` | Official variants (attributes, extension, size, URL) | No |
| `ambientcg_download_asset` | Download one exact variant (requires `confirm_download: true`) | Yes |
| `ambientcg_list_categories` | Category list with asset counts | No |
| `ambientcg_list_collections` | Collection list with asset counts | No |

## Verified API behaviour

- `GET /assets` returns `{ totalResults, nextPageHttp, currentPageHttp, previousPageHttp, assets }`
  — paginate with `offset`, not page numbers.
- `include` accepts **only** `title`, `tags`, `previews`, `downloads` (comma-joined).
- `GET /assets?id=Wood099&include=downloads` returns that one asset.
- `/categories` returns an array; `/collections` returns an **object**, not an array.
- Download URLs look like `https://ambientcg.com/get?file=Wood099_1K-JPG.zip`.

## Working order

1. `ambientcg_search_assets` — add `include_downloads: true` only when you need URLs immediately.
2. `ambientcg_get_asset` — confirm title, tags and previews fit the art direction.
3. `ambientcg_get_download_options` — read the real `attributes` labels.
4. `ambientcg_download_asset` with the **exact** `attributes` string (`"1K-JPG"`, `"2K-PNG"`, …).

## Size and format policy

- Start at **1K** for mobile; 2K for hero materials only. 4K/8K are far too heavy for Android.
- Download the map set that matches the material. ambientCG zips normally contain colour, normal,
  roughness, AO, displacement and metalness maps.
- **Assign maps correctly**: normal is normal (not bump as colour), roughness is roughness,
  metalness is metalness, AO is AO. Do not feed a grayscale mask into the base-colour slot.
- The server enforces a **100 MiB** single-file cap and a **250 MiB** per-run cap.

## Destination rules

Downloads are restricted to:

```
<project>/assets/external/ambientcg/
```

Real-path resolution, absolute paths and `../` traversal are rejected; symlink escapes are
rejected; files are written as `.part` and renamed only after validation. Use relative paths such
as `materials/Wood099/Wood099_1K-JPG.zip`.

Set `AMBIENTCG_PROJECT_ROOT` if the project root cannot be auto-detected.

## Licence and entitlement

- ambientCG assets are **CC0**. Keep the licence record and provenance with the asset.
- A Patreon token only unlocks early-access benefits. **Never** ask the owner to pay, and never
  treat metadata access as file entitlement. If a variant needs an account or tier, report it and
  skip it.
- Each download appends a record to `assets/external/ambientcg/manifest.json` including the
  SHA-256 (ambientCG publishes no per-file hash — the record states this explicitly).

## Art direction guard

Prefer the bible's regional material vocabulary: Japanese-inspired meadow and rice-terrace timber,
bamboo, thatched and ceramic-tiled roofs, moss, gravel, soil, stone walls, water edges. ambientCG is photoreal —
use it where PBR honesty helps (terrain, architecture) and keep the stylised voxel look for props,
or plan a deliberate conversion pass.

## Failure handling

- No unbounded retries; honour HTTP errors and rate limits.
- Never bulk-download. Targeted pulls only.
- A failed download leaves no partial file behind.
