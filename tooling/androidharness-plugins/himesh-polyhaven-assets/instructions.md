# Poly Haven Asset Connector — instructions

This plugin gives the agent live, official access to **Poly Haven** (CC0 HDRIs, PBR textures,
models) through `api.polyhaven.com`. It is for the **ELARUNE: THE WORLDWEAVE** Godot 4.7.2
project. It is not a game plugin and does not touch `addons/`.

## What it provides

A local MCP server (`himesh-polyhaven`, launched as `node {plugin:root}/server.js`) exposing five
provider-prefixed tools:

| Tool | Purpose | Writes files? |
| --- | --- | --- |
| `polyhaven_search_assets` | Search the catalogue by text, type or category | No |
| `polyhaven_get_asset` | Full metadata for one asset ID | No |
| `polyhaven_get_download_options` | Every variant: kind, resolution, format, size, MD5, URL | No |
| `polyhaven_download_asset` | Download one exact variant (requires `confirm_download: true`) | Yes |
| `polyhaven_list_categories` | Official category list for a type | No |

## Working order

1. `polyhaven_search_assets` with a text query and `type` (`textures`, `hdris`, `models`).
2. `polyhaven_get_asset` to confirm the asset suits the art direction.
3. `polyhaven_get_download_options` to see what actually exists. Never guess a URL.
4. `polyhaven_download_asset` with the **exact** `file_kind`, `resolution`, `format` returned in
   step 3, plus `confirm_download: true` and a relative `destination`.

## Size and format policy (mobile-first)

- Default to **1k**; use **2k** for materials seen up close. Only use 4k+ for a hero asset with a
  stated reason — the API serves up to 8k, which is far too heavy for Android.
- Download **only the maps the material needs**: usually Diffuse + `nor_gl` + Rough (or an ARM
  pack). Never pull every format.
- Prefer `jpg` for diffuse/roughness (smaller) and `png` for normal maps if banding appears.
- Models: prefer `gltf` and keep dependencies together.
- The server enforces a **100 MiB** single-file cap and a **250 MiB** per-run cap.

## Destination rules

All downloads land under:

```
<project>/assets/external/polyhaven/
```

The server resolves the real path, rejects absolute paths, rejects `../` traversal, rejects
symlink escapes, writes to a `.part` file and renames only after the size and hash checks pass.
Pass a relative path such as `textures/plaster/yellow_plaster_02_diff_1k.jpg`.

If the project root cannot be found, set `POLYHAVEN_PROJECT_ROOT` to the absolute project path.

## Licence and attribution

- Poly Haven **asset content is CC0** — commercial use, no attribution required.
- The **live API** terms require a clear user-facing credit: **"Powered by Poly Haven"**. Add this
  to the game's credits screen and keep it there.
- Every successful download appends a provenance record to
  `assets/external/polyhaven/manifest.json` (provider, asset ID, URLs, UTC retrieval date, licence,
  bytes, expected/actual MD5, local path, import status, intended use).

## Art direction guard

This project is ELARUNE: THE WORLDWEAVE, whose visual target is Storybook Voxel Realism: stylised
voxel-inspired architecture, chunky silhouettes, hand-painted colour accents and cinematic lighting
at human scale. Poly Haven
content is photoreal. Use it for **grounding and material reference**, or convert deliberately:
prioritise weathered timber, bark, foliage, rock, moss, soil, gravel paths, roof tiles and water.
Reject assets whose photorealism clashes with the voxel look unless a conversion plan exists.

## Failure handling

- Respect HTTP errors and rate limits; the server does no unbounded retry.
- A hash mismatch discards the partial file and reports the failure — do not retry in a loop.
- Never bulk-download the library. This is a targeted asset pipeline, not a mirroring tool.
