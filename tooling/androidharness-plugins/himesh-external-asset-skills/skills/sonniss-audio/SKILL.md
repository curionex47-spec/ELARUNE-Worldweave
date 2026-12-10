---
name: sonniss-audio
description: >
  Bring Sonniss #GameAudioGDC 2026 royalty-free sound effects into the ELARUNE: THE WORLDWEAVE Godot project
  correctly: identify the five official part URLs, understand EULA v2.0 (effective 27 August 2026)
  including the express prohibition on AI training, download multi-gigabyte parts manually in a
  browser because the connector caps are 100 MiB per file and 250 MiB per process, validate ZIP
  signatures, extract safely in staging, and record archives and individual audio files with locally
  calculated checksums. Use when the game needs SFX, ambience, foley or impacts. Covers the official
  track list handoff, metadata-only indexing, and the no-redistribution and no-AI-training rules. Not
  for selling the effects as they come, not for publishing a sound library, and not for AI.
---

# Sonniss audio — full operating skill

## 1. Purpose

The **#GameAudioGDC 2026** bundle is 7.47GB+ of royalty-free, commercially usable sound effects from
Sonniss's vendor partners. This skill gets the right parts into
`assets/external/sonniss/gdc2026/` with a clean provenance trail and a hard stop on the two things the
licence forbids most sharply: redistributing the effects as effects, and AI training.

## 2. Why this connector has no downloader

| Fact | Value |
| --- | --- |
| Bundle size | 7.47GB+ |
| File count | 347+ sound-effect files |
| Packaging | five separately named ZIP parts |
| Project single-file cap | 100 MiB |
| Project per-process cap | 250 MiB |

The caps are correct and are **not** raised. A 1.5GB part cannot pass a 100 MiB cap, and bypassing it
would be a policy violation. So the owner downloads in a browser from
<https://gdc.sonniss.com/> and this connector records what landed.

## 3. EULA v2.0 — effective 27 August 2026

Verified at <https://sonniss.com/gdc-bundle-license/>. Governed by English law.

### Granted

- Worldwide, non-exclusive, royalty-free licence.
- Unlimited number of projects, for the lifetime of the licensee.
- Personal **and** commercial use.
- Modification allowed.
- **No attribution required.**
- Public performance / synchronisation **within the licensee's project**: games, film, TV, video,
  podcasts, apps and interactive projects.
- Finished projects may be shared, published and sold normally.
- Files may be shared with team members working on the project.
- Seeding official **Sonniss-published** torrents is permitted.

### Prohibited

- Selling the sound effects **"as they come."**
- Distributing, publishing, sub-licensing or otherwise supplying the effects **as sound effects** to
  anyone — unmodified, modified or re-designed — alone or inside a library, sample pack, asset pack,
  template or SDK.
- Modifying the effects with intent to claim authorship of the original recording.
- Third-party repacks and re-uploads are not covered by the torrent allowance.
- **Using the effects to train, develop or enhance AI technologies**, including systems capable of
  generating sounds or works in a similar style or genre, without written permission.

### Agent policy — no AI, ever

- Never upload audio files or clips to an AI service.
- Never generate embeddings or features from sound content.
- Never run AI sound recognition or classification.
- **Filenames and ordinary metadata only.**
- Never commit Sonniss archives or extracted WAVs to a public repository.
- Include them only as synchronised audio inside the finished game.

## 4. Tools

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

None of them downloads. None of them uploads. None browses arbitrary paths.

## 5. The five official parts

| Part | Filename |
| --- | --- |
| 1 | `Sonniss.com-GDC2026-GameAudioBundle1of5.zip` |
| 2 | `Sonniss.com-GDC2026-GameAudioBundle2of5.zip` |
| 3 | `Sonniss.com-GDC2026-GameAudioBundle3of5.zip` |
| 4 | `Sonniss.com-GDC2026-GameAudioBundle4of5.zip` |
| 5 | `Sonniss.com-GDC2026-GameAudioBundle5of5.zip` |

Primary downloads are at `https://downloads.sonniss.com/…`. An official **Google Drive mirror** and an
**official torrent** are linked from <https://gdc.sonniss.com/>. **Do not invent mirror IDs or URLs** —
open the page and use the link shown there.

## 6. Storage guidance

Before starting:

1. Check free space. 7.47GB+ of archives, plus extracted audio, plus Godot's own imports, can exceed
   the budget on a phone-sized device.
2. Download **one part** first. The official page offers each part separately.
3. **Do not assume all five parts are needed to extract one part.** Validate archive structure after
   the first download.
4. Extract, review, audition, keep what you need, then decide about the next part.

## 7. Workflow — worked example

```
1. Check free space.
2. sonniss_list_gdc2026_parts { include_storage_guidance: true }
3. Download part 1 in a browser into
   assets/external/sonniss/gdc2026/archives/
4. sonniss_record_downloaded_part {
     part_number: 1,
     local_archive_path: "Sonniss.com-GDC2026-GameAudioBundle1of5.zip",
     confirm_recorded: true
   }
   -> verifies the PK signature, computes bytes + SHA-256
5. sonniss_get_tracklist_reference { }
   -> open the landing page, follow the official track list, note exact filenames
6. Extract safely in a staging directory; inspect entries; nothing is executed.
7. Move chosen files into assets/external/sonniss/gdc2026/audio/
8. sonniss_record_extracted_audio {
     part_number: 1,
     filename: "Door_Wood_Slam_01.wav",
     local_path: "Door_Wood_Slam_01.wav",
     confirm_recorded: true,
     supplier: "344 Audio",
     category: "doors",
     intended_use: "village house door"
   }
```

The connector **computes** bytes and SHA-256 from the file on disk and **rejects** the record if
`filename` does not match the real basename.

## 8. Archive validation

`sonniss_record_downloaded_part` refuses a file that does not start with the ZIP magic `PK`. An HTML
error page or a login screen saved as `.zip` is a common failure mode; it is caught here rather than
discovered at extraction time.

If you pass `expected_bytes` or `expected_sha256`, they must match what is on disk.

## 9. Extraction safety

- Extract in a **staging** directory, never straight into the Godot project.
- Inspect the entry list before trusting it.
- Nothing from an archive is executed.
- Reject entries that escape the staging folder.
- Only then copy chosen files into `assets/external/sonniss/gdc2026/audio/`.

## 10. Track list discipline

- The official list is a Google Sheets document linked from the bundle page. This integration does not
  store or fabricate that URL.
- **Never claim a track exists** unless it is in the sheet or physically present in a local archive.
- **Never infer a supplier or category from an ambiguous filename.** Omit the field instead. The
  connector rejects `supplier`/`category` values like `"unknown"` for this reason.

## 11. Paths and containment

```
assets/external/sonniss/gdc2026/archives/    downloaded part ZIPs
assets/external/sonniss/gdc2026/audio/       extracted audio
assets/external/sonniss/gdc2026/manifest.json
```

`SONNISS_PROJECT_ROOT` is declared inside the MCP server declaration in `plugin.json`. `project_root`
may override it. Containment uses `realpath`; traversal, absolute paths and symlink escapes are
rejected. `sonniss_list_local_assets` only ever looks inside the Sonniss provider folder.

## 12. Manifest shape

```json
{
  "schema_version": 1,
  "provider": "sonniss",
  "product": "gdc2026",
  "eula_version": "2.0",
  "eula_effective": "2026-08-27",
  "ai_training_prohibited": true,
  "standalone_redistribution_prohibited": true,
  "entries": [
    {
      "event": "audio_extracted",
      "part": 1,
      "filename": "Door_Wood_Slam_01.wav",
      "local_path": "assets/external/sonniss/gdc2026/audio/Door_Wood_Slam_01.wav",
      "bytes": 88200,
      "sha256_locally_calculated": "…",
      "hash_verified": false,
      "supplier": "344 Audio",
      "category": "doors",
      "metadata_inferred": false,
      "eula_version": "2.0",
      "ai_training_prohibited": true,
      "standalone_redistribution_prohibited": true,
      "stage": "safely_extracted"
    }
  ]
}
```

Append-only, atomic, locked. Corrupt manifests are refused, never overwritten.

## 13. Stage ladder

```
pending_download → manually_downloaded → checksum_recorded
                → safely_extracted → godot_imported → integrated_in_game
```

`godot_imported` requires `godot_import_evidence`; `integrated_in_game` requires `scene_reference`.
An archive on disk is **not** extraction, import or integration.

## 14. Common mistakes

- Trying to download a part through the connector. It will not, by design.
- Assuming the 100 MiB cap is a bug to fix. It is the policy.
- Marking audio `integrated_in_game` because a file exists in `audio/`.
- Guessing a supplier from a filename prefix.
- Uploading a WAV to a transcription or sound-classification service — forbidden.
- Committing the bundle to git.

## 15. Missing connector

If `sonniss_*` tools are unavailable, the plugin is not installed, enabled or approved. Do not
fabricate results. Either ask the owner to install it (Settings → Coding → Plugins, project scope,
then approve `node {plugin:root}/server.js`), or handle it by hand and record part number, official
source URL, path, bytes, SHA-256, EULA version and intended use yourself.

## 16. Related

- `quaternius-assets` — stylised 3D model packs
- `asset-library-workflow` — full pipeline and mobile budgets
- `kenney-assets` — free CC0 audio and prop kits as a lower-risk alternative
