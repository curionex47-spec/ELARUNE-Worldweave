---
name: ambientcg-assets
description: >
  Fetch CC0 PBR materials, HDRIs, decals and models from ambientCG through its documented v3 API
  using the ambientcg_* MCP tools. Use when the ELARUNE: THE WORLDWEAVE project needs tiling PBR sets
  (wood, stone, plaster, fabric, ground, roof), correct normal/roughness/metalness maps, or
  category and collection discovery. Covers pagination, `include` semantics, variant selection and
  confirmed size-capped downloads into assets/external/ambientcg/ with SHA-256 provenance. Not for
  paid early-access tiers, not for bulk mirroring, and not for guessing map channel assignments.
---

# ambientCG assets

Docs: <https://docs.ambientcg.com/api/v3/> · Catalogue: <https://ambientcg.com/> · Licence:
<https://ambientcg.com/license>

## Non-negotiables

- Assets are **CC0**. Keep the licence record with the asset.
- A Patreon token only unlocks early access. **Never** ask the owner to pay. Metadata access is not
  file entitlement — if a variant needs an account or tier, report it and skip it.
- Never scrape or bypass access controls.

## Tools

```
ambientcg_search_assets        { q, type, sort, limit, offset,
                                 include_downloads?, include_previews? }
ambientcg_get_asset            { asset_id }
ambientcg_get_download_options { asset_id, resolution?, format? }
ambientcg_download_asset       { asset_id, attributes, destination,
                                 confirm_download, max_bytes?, overwrite?, intended_use? }
ambientcg_list_categories      { }
ambientcg_list_collections     { limit }
```

## Verified API shapes

- `GET /assets` → `{ totalResults, nextPageHttp, currentPageHttp, previousPageHttp, assets }`.
  Paginate with `offset`; there are no page numbers.
- `include` accepts **only** `title`, `tags`, `previews`, `downloads` — comma-joined. Unknown
  values (including `all`, `description`, `creator`) are ignored.
- Without `include`, each asset contains only `{ "id": ... }` — that is expected, not an error.
- `GET /categories` → array of `{ id, title, type, numberOfAssets }` (224 entries at time of test).
- `GET /collections` → an **object** keyed `"0"`, `"1"`, … — must be converted to an array.
- Download URLs: `https://ambientcg.com/get?file=Wood099_1K-JPG.zip`. No per-file hash is
  published, so the server records size + SHA-256 at retrieval and marks `hash_verified: false`.

## Map correctness

Assigning channels wrongly is the most common silent quality bug:

| Map | Godot use |
| --- | --- |
| Colour / Diffuse | `albedo_texture` |
| Normal (GL) | `normal_texture` (`normal_enabled`) |
| Roughness | `roughness_texture` (channel R) |
| Metalness | `metallic_texture` (channel B) |
| AO | occlusion (channel R, via ORM if combined) |
| Displacement | not in base material; use for terrain if needed |

Do not feed a grayscale roughness map into the base-colour slot.

## Example call

```json
{
  "asset_id": "Wood099",
  "attributes": "1K-JPG",
  "destination": "materials/Wood099/Wood099_1K-JPG.zip",
  "confirm_download": true,
  "intended_use": "village timber beams"
}
```

## Safety and limits

- Restricted to `assets/external/ambientcg/`; absolute paths, `../` and symlink escapes rejected.
- 100 MiB per file, 250 MiB per run, `.part` temp file, atomic rename, no overwrite without flag.
- No unbounded retries; honour HTTP errors and rate limits.

## Art direction

Prefer Japanese-countryside and village-survival vocabulary: weathered timber, bamboo, thatch,
clay tile, moss, gravel, soil, stone walls, water margins. Photoreal PBR works for terrain and
architecture; keep props stylised or plan a conversion pass.
