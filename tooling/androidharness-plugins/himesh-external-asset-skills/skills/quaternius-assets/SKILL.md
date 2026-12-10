---
name: quaternius-assets
description: >
  Bring Quaternius stylised 3D model packs into the ELARUNE: THE WORLDWEAVE Godot project without violating the
  provider's terms or the project's art direction. Use when the world needs low-poly modular terrain,
  nature kits (trees, plants, rocks, bushes), crop growth stages, animated animals or medieval village
  buildings. Covers the known official pack pages, the mandatory per-pack licence and free-tier
  confirmation gate (CC0 vs QAL, free subset vs paid Source kit), the manual official handoff, project
  path containment, locally calculated checksums, and the stage ladder from download to integration.
  Quaternius publishes no public API, so this skill never crawls, scrapes or auto-downloads. Not for
  paid-only content and not for claiming a library-wide licence.
---

# Quaternius assets — full operating skill

## 1. Purpose

Quaternius publishes stylised low-poly 3D packs that closely match this project's
Storybook Voxel Realism art direction. This skill gets them into
`assets/external/quaternius/` with an honest paper trail, and stops short of any claim the evidence
does not support.

## 2. Prerequisite

The **`himesh-quaternius-assets`** connector plugin must be installed, enabled and its MCP server
approved. It provides five tools:

| Tool | Writes files | Network |
| --- | --- | --- |
| `quaternius_list_recommended_packs` | No | None |
| `quaternius_get_pack_details` | No | None |
| `quaternius_get_download_handoff` | No | None |
| `quaternius_record_pack` | Manifest only | None |
| `quaternius_record_manual_import` | Manifest only | None |

The connector contains **no network code at all**.

## 3. The access reality — read before planning

- Quaternius has **no documented public API**.
- This integration must not crawl the catalogue, call hidden endpoints, scrape at scale, or enumerate
  download/CDN URLs.
- The correct pattern is **owner-assisted handoff**: a human opens the official page, reads the
  licence and price, and downloads with the site's own Download control.

If someone asks for "automatic Quaternius search", the honest answer is that no such API exists and
the connector deliberately does not fake one.

## 4. Recommended packs

| Pack | Contents | Useful for |
| --- | --- | --- |
| Cube World Kit | 108 models, animated, textured | Modular terrain blocks and world prop base |
| Stylized Nature MegaKit | 116 nature models | Forest edges, meadows, riverbanks, foliage |
| Ultimate Crops Pack | 102 crops, five growth stages | Farm plots and the village-survival loop |
| Ultimate Animated Animal Pack | 12 animals, 12+ animations each | Livestock and wildlife locomotion |
| Medieval Village Pack | 44 buildings and props | Houses, shops, street furniture |

**Do not download all five.** Pick what the current milestone needs. Each pack adds polycount,
texture memory and art-direction risk.

## 5. Workflow — worked example (Cube World Kit)

```
1. quaternius_list_recommended_packs { category: "world" }
2. Open https://quaternius.com/packs/cubeworldkit.html in a browser.
3. Read the licence panel: currently CC0. Note the price/tier text verbatim.
4. quaternius_get_pack_details {
     page_url: "https://quaternius.com/packs/cubeworldkit.html",
     title: "Cube World Kit",
     licence: "CC0",
     tier: "Standard (free)",
     formats: "FBX, OBJ, Blend, glTF"
   }
5. Use the page's own Download control. Never hand-build a file URL.
6. Inspect the licence .txt inside the archive.
7. Extract to assets/external/quaternius/cubeworldkit/
8. quaternius_record_manual_import {
     page_url: "https://quaternius.com/packs/cubeworldkit.html",
     pack_name: "Cube World Kit",
     destination: "cubeworldkit",
     confirm_import: true,
     licence: "CC0",
     intended_use: "modular world blocks for the village map"
   }
9. quaternius_record_pack {
     page_url: "https://quaternius.com/packs/cubeworldkit.html",
     pack_name: "Cube World Kit",
     licence: "CC0",
     owner_confirmed_licence: true,
     owner_confirmed_free_tier: true,
     tier_confirmation: "Free, no price shown on the pack page",
     licence_file_name: "License.txt",
     licence_file_path: "cubeworldkit/License.txt",
     local_path: "cubeworldkit",
     formats: "FBX, OBJ, Blend, glTF",
     intended_use: "modular world blocks"
   }
```

`quaternius_record_manual_import` computes the file count, total bytes and the SHA-256 of every
licence/readme file it finds. `quaternius_record_pack` computes bytes and the SHA-256 of a supplied
`local_path` file.

## 6. The licence gate — why recording can refuse

`quaternius_record_pack` throws unless **all four** are satisfied:

| Argument | Required value |
| --- | --- |
| `owner_confirmed_licence` | exactly `true` |
| `owner_confirmed_free_tier` | exactly `true` |
| `licence` | non-empty, the exact per-pack string |
| `tier_confirmation` | non-empty, what you actually saw |

This exists because **there is no library-wide licence**. A pack being "from Quaternius" tells you
nothing about its terms.

### CC0 vs QAL

| | CC0 | Quaternius Asset License v1.0 |
| --- | --- | --- |
| Commercial use | Yes | Yes |
| Modification | Yes | Yes |
| Attribution | Not required | Not required |
| Resell the assets as assets | Permitted by CC0 | **Forbidden** |
| Redistribute as a standalone pack | Permitted by CC0 | **Forbidden** |
| Ship inside a finished game | Yes | Yes |

QAL v1.0 (last updated 2026-08-28) permits incorporating the assets into a completed game but forbids
reselling or redistributing the assets themselves as standalone assets or packs. Project policy
prohibits redistributing source assets in either case, so every record carries
`standalone_redistribution_prohibited: true`.

### Free subset vs paid Source kit

Some packs offer a free Standard subset plus paid Source-kit or Patreon rewards. If the page shows a
price for the tier you want:

1. **Stop.** Do not download it as free.
2. Do not record it with `owner_confirmed_free_tier: true`.
3. Record the exact tier you did download, e.g. `"Standard (free subset)"`.

## 7. Paths and containment

```
assets/external/quaternius/<pack_slug>/
assets/external/quaternius/manifest.json
```

- `QUATERNIUS_PROJECT_ROOT` is declared inside the MCP server declaration in `plugin.json`.
- `project_root` may be passed explicitly and takes precedence.
- Absolute paths, `../` traversal and symlink escapes are rejected using `realpath`.
- Never write outside the Godot project.

## 8. Checksums — local, never provider-verified

Quaternius publishes no per-file hash in this integration. Therefore:

- `hash_verified` is always `false`;
- `sha256_locally_calculated` carries the digest;
- `checksum_note` explains that it is provenance data, not a provider checksum.

Never describe a locally computed digest as "verified by Quaternius".

## 9. Stage ladder

```
owner_selected → pending_download → manually_downloaded → checksum_recorded
              → safely_extracted → godot_imported → integrated_in_game
```

Guards enforced by the connector:

- `godot_imported` requires `godot_import_evidence` (e.g. the `.import` file path).
- `integrated_in_game` requires `scene_reference` (e.g. `res://scenes/village.tscn`).

A folder existing on disk is **not** import. An import in Godot is **not** integration in a scene.

## 10. Manifest shape

```json
{
  "schema_version": 1,
  "provider": "quaternius",
  "entries": [
    {
      "event": "pack_recorded",
      "asset_id": "cube-world-kit",
      "pack_name": "Cube World Kit",
      "source_page": "https://quaternius.com/packs/cubeworldkit.html",
      "license": "CC0",
      "owner_confirmed_licence": true,
      "owner_confirmed_free_tier": true,
      "tier_confirmation": "Free, no price shown on the pack page",
      "license_evidence": { "included_file_name": "License.txt", "included_file_sha256_locally_calculated": "…" },
      "bytes": 12345678,
      "sha256_locally_calculated": "…",
      "hash_verified": false,
      "stage": "checksum_recorded",
      "intended_use": "modular world blocks"
    }
  ]
}
```

Append-only, atomic writes under a lock. A corrupt or unexpected manifest is **refused**, never
overwritten.

## 11. Common mistakes

- Recording a pack with `licence: "CC0"` because the *site* looks CC0 — check the specific pack.
- Downloading five packs "to have options" — polycount and texture budget suffer.
- Marking `stage: "godot_imported"` because files are on disk.
- Hand-building a download URL — it may hit a paid tier or the wrong artifact.
- Using the Quaternius name to imply endorsement. It does not endorse this game and did not create it.

## 12. Missing connector

If `quaternius_*` tools are unavailable, the plugin is not installed, enabled or approved. Do not
fabricate results and do not scrape. Either ask the owner to install it (Settings → Coding → Plugins,
project scope, then approve `node {plugin:root}/server.js`), or proceed by hand: browse the official
page, download manually into `assets/external/quaternius/`, and record source page, exact licence,
tier, formats, bytes, SHA-256 and intended use yourself.

## 13. Related

- `sonniss-audio` — the audio bundle
- `asset-library-workflow` — full pipeline, style rules and mobile budgets
- `polyhaven-assets`, `ambientcg-assets`, `kenney-assets` — the other four providers
