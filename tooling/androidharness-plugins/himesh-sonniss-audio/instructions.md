# Sonniss Audio Connector — instructions

Bundle index, licence guide and provenance recorder for the official **Sonniss #GameAudioGDC 2026**
bundle, for the **ELARUNE: THE WORLDWEAVE** Godot 4.7.2 project.

## This connector does not download

The bundle is **7.47GB+** across **five** separately named ZIP parts. The project's connector policy
caps a single file at **100 MiB** and a process at **250 MiB**. Those caps are correct and are **not**
raised or bypassed here.

You download parts yourself in a browser from <https://gdc.sonniss.com/>. This server records what
landed, and nothing else.

## Licence — EULA v2.0, effective 27 August 2026

Verified against <https://sonniss.com/gdc-bundle-license/>.

**Granted:** worldwide, non-exclusive, royalty-free; unlimited projects for life; personal and
commercial; modification allowed; no attribution required; synchronisation in games, film, TV, video,
podcasts, apps and interactive projects; finished projects may be shared, published and sold; files
may be shared with team members working on the project; seeding official Sonniss torrents is allowed.

**Prohibited:**

- selling the effects "as they come";
- distributing, publishing, sub-licensing or supplying the effects **as sound effects** to anyone —
  unmodified, modified or re-designed — alone or inside a library, sample pack, asset pack, template
  or SDK;
- claiming authorship of the original recording;
- **using the effects to train, develop or enhance AI technologies**, including sound-generation
  systems, without written permission.

**NO AI TRAINING — agent policy:** never upload audio files or clips to an AI service, never build
embeddings from sound, never run AI sound recognition. Filenames and ordinary metadata only.

**Never** commit Sonniss archives or extracted WAVs to a public repository. Include them only as
synchronised audio inside the finished game.

## Tools

| Tool | Purpose | Downloads? |
| --- | --- | --- |
| `sonniss_list_gdc2026_parts` | Five official part URLs + landing page + storage guidance | No |
| `sonniss_get_license_summary` | EULA version, date, grants, restrictions | No |
| `sonniss_get_tracklist_reference` | Where the official track list is linked | No |
| `sonniss_record_downloaded_part` | Record a manually downloaded part | No |
| `sonniss_record_extracted_audio` | Record one extracted audio file | No |
| `sonniss_list_local_assets` | List only the Sonniss provider folder | No |

## Mirrors

The official **Google Drive** mirror and **official torrent** are linked from the landing page. This
connector does not know, store or invent those URLs. Open the page and use the link shown there.

## Working order

1. Check free space. The complete bundle is 7.47GB+.
2. `sonniss_list_gdc2026_parts` — pick **one** part to start.
3. Download that part in a browser to `assets/external/sonniss/gdc2026/archives/`.
4. `sonniss_record_downloaded_part` with `confirm_recorded: true`. It verifies the file exists, is a
   real ZIP (`PK` signature) and computes its SHA-256.
5. Extract safely into a staging folder; inspect entries; move chosen files into `.../audio/`.
6. `sonniss_record_extracted_audio` per file, with the exact filename.

## Paths

```
assets/external/sonniss/gdc2026/archives/   downloaded part ZIPs
assets/external/sonniss/gdc2026/audio/      extracted audio
assets/external/sonniss/gdc2026/manifest.json
```

`SONNISS_PROJECT_ROOT` is declared inside the MCP server declaration in `plugin.json`.

## Honesty rules

- Never claim a track exists unless it is in the official track list or physically present locally.
- Never infer a supplier or category from an ambiguous filename; omit the field instead.
- Every SHA-256 is **locally calculated** — never provider-verified.
- An archive existing is **not** extraction, import or integration.

## Manifest policy flags

Every audio entry carries `ai_training_prohibited: true` and
`standalone_redistribution_prohibited: true`, with `eula_version` preserved.

## Scope

This plugin indexes and records **audio provenance**. It does not create scenes, gameplay or world
content and does not change `project.godot`.
