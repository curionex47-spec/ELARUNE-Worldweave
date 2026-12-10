---
name: polyhaven-assets
description: >
  Fetch CC0 HDRIs, PBR textures and models from Poly Haven through its official API using the
  polyhaven_* MCP tools. Use when the ELARUNE: THE WORLDWEAVE project needs ground-truth materials
  (timber, bark, rock, moss, soil, gravel, water), sky/environment lighting from an HDRI, or a
  reference model. Covers search, metadata, variant selection, confirmed size-capped downloads
  into assets/external/polyhaven/ and MD5-verified provenance. Not for scrounging random
  photoreal props into a stylised voxel world, and not for bulk mirroring the library.
---

# Poly Haven assets

Poly Haven API: <https://api.polyhaven.com> · Terms: <https://polyhaven.com/our-api>

## Non-negotiables

- **Asset content is CC0.** No attribution needed for the files themselves.
- **The live API requires the credit "Powered by Poly Haven"** in any product that uses it. Put it
  in the credits screen and keep it.
- Always send an honest User-Agent. The server already does (`HimeshLaraAssetConnector/1.0`).
  Never impersonate a browser.

## Tools

```
polyhaven_search_assets      { query, type, category, limit, offset }
polyhaven_get_asset          { asset_id }
polyhaven_get_download_options { asset_id, file_kind?, resolution? }
polyhaven_download_asset     { asset_id, file_kind, resolution, format,
                               destination, confirm_download, max_bytes?, overwrite?, intended_use? }
polyhaven_list_categories    { type }
```

## Verified API shapes

- `GET /assets?t=textures|hdris|models` → object keyed by asset id. Texture set is ~875 entries
  (~860 KB), so the server caches it for 5 minutes.
- `GET /files/{id}` → `{ fileKind: { resolution: { format: { size, md5, url } } } }`.
  Real texture file kinds include `Diffuse`, `nor_gl`, `nor_dx`, `Rough`, `AO`, `arm`,
  `Displacement`, `blend`, `gltf`, `mtlx`.
- `GET /categories/{type}` — **path segment, not `?t=`**. `?t=` returns HTTP 400.
- Download host is `dl.polyhaven.org`.

## Choosing a variant

1k is the mobile default. 2k for hero materials. 4k+ only with a stated reason. Download only the
maps the material uses — typically Diffuse + `nor_gl` + Rough. JPG for diffuse and roughness, PNG
for normals if banding shows.

## Example call

```json
{
  "asset_id": "yellow_plaster_02",
  "file_kind": "Diffuse",
  "resolution": "1k",
  "format": "jpg",
  "destination": "textures/plaster/yellow_plaster_02_diff_1k.jpg",
  "confirm_download": true,
  "intended_use": "village wall base plaster"
}
```

## Safety and limits

- The server rejects absolute paths, `../` traversal and symlink escapes; everything lands under
  `assets/external/polyhaven/`.
- 100 MiB per file, 250 MiB per server run.
- MD5 from the API is verified; a mismatch discards the partial file.
- Never bulk-download. Never retry a failing download in a tight loop.

## Art direction

Poly Haven is photoreal; this game targets Storybook Voxel Realism. Use it for terrain and
architecture grounding, or convert deliberately. Reject anything whose realism fights the world.
