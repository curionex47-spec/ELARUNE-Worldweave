---
name: sonniss-audio
description: >
  Operate the Sonniss connector for the ELARUNE: THE WORLDWEAVE Godot project: list the five official
  #GameAudioGDC 2026 part URLs, read the EULA v2.0 summary (including the express AI-training
  prohibition), point to the official track list, and record manually downloaded archives and safely
  extracted audio with locally calculated checksums. Use when the game needs royalty-free sound
  effects, ambience, foley or impact audio. This connector never downloads the 7.47GB+ bundle, never
  uploads audio and never browses arbitrary paths. Not for AI training, not for redistributing sound
  libraries, and not for selling the effects as they come.
---

# Sonniss connector — operating skill

**Requires the `himesh-sonniss-audio` connector plugin.** If the `sonniss_*` tools are absent, see
*Missing connector* below.

## Why there is no downloader

The bundle is **7.47GB+** in **five** parts. The project caps a file at **100 MiB** and a process at
**250 MiB**. Those caps are correct. Download in a browser; record here.

## Tools

```
sonniss_list_gdc2026_parts      { include_storage_guidance? }
sonniss_get_license_summary     { }
sonniss_get_tracklist_reference { }
sonniss_record_downloaded_part  { part_number, local_archive_path, confirm_recorded,
                                  expected_bytes?, expected_sha256?, source_url?, project_root? }
sonniss_record_extracted_audio  { part_number, filename, local_path, confirm_recorded,
                                  supplier?, category?, intended_use?, stage?,
                                  godot_import_evidence?, scene_reference?, project_root? }
sonniss_list_local_assets       { include_files?, limit?, project_root? }
```

## Non-negotiable licence rules

EULA v2.0, effective **27 August 2026**:

- **Allowed:** royalty-free commercial use, modification, no attribution, synchronisation in games and
  interactive projects, selling the finished project, sharing files with project team members,
  seeding official Sonniss torrents.
- **Forbidden:** selling the effects "as they come"; distributing or sub-licensing them **as sound
  effects** in any library/pack/template/SDK; claiming authorship of the original recording.
- **Forbidden, expressly: using the effects to train, develop or enhance AI technologies**, including
  sound-generation systems.

**Agent policy:** never upload audio to an AI service, never build embeddings from sound, never run AI
sound recognition. Filenames and ordinary metadata only. Never commit Sonniss archives or WAVs to a
public repository.

## Workflow

1. Check free space — the complete bundle is 7.47GB+.
2. `sonniss_list_gdc2026_parts` — start with **one** part.
3. Download it in a browser into `assets/external/sonniss/gdc2026/archives/`.
4. `sonniss_record_downloaded_part` with `confirm_recorded: true` — verifies the ZIP signature and
   computes SHA-256.
5. Extract safely in staging, inspect entries, move chosen files into `.../audio/`.
6. `sonniss_record_extracted_audio` per file with the **exact** filename.

## Honesty rules

- Never claim a track exists unless it is in the official track list or physically present locally.
- Never infer a supplier or category from an ambiguous filename — omit the field.
- A recorded archive is **not** extraction, import or integration.
- Every digest is locally calculated, never provider-verified.

## Stage vocabulary

`pending_download` → `manually_downloaded` → `checksum_recorded` → `safely_extracted` →
`godot_imported` → `integrated_in_game`

`godot_imported` requires `godot_import_evidence`; `integrated_in_game` requires `scene_reference`.

## Missing connector

If `sonniss_*` tools are unavailable, the plugin is not installed, enabled or approved. Do not
fabricate results. Ask the owner to install it (Settings → Coding → Plugins, project scope, then
approve `node {plugin:root}/server.js`), or handle it by hand and record provenance manually.

## Related

- `quaternius-assets` — stylised 3D model packs
- `asset-library-workflow` — the full end-to-end pipeline
