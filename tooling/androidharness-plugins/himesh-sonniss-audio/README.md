# himesh-sonniss-audio

AndroidHarness plugin — Sonniss **#GameAudioGDC 2026** bundle index and provenance connector for the
**ELARUNE: THE WORLDWEAVE** Godot 4.7.2 project.

- **Plugin ID:** `himesh-sonniss-audio`
- **Version:** 1.0.0
- **Format:** `AndroidHarness`
- **MCP server:** `himesh-sonniss` → `node {plugin:root}/server.js`
- **Project root env:** `SONNISS_PROJECT_ROOT`
- **Bundle page:** <https://gdc.sonniss.com/>
- **EULA:** <https://sonniss.com/gdc-bundle-license/>

## What this is — and is not

**Is:** a bundle index, licence guide, local import manager and provenance recorder.

**Is not:** a large-file downloader. The bundle is **7.47GB+** across **five** parts. The project
policy caps a file at **100 MiB** and a process at **250 MiB**; those caps are not raised. You
download in a browser; this server records what landed.

## Contents

```
plugin.json                        manifest (AndroidHarness schema)
instructions.md                    plugin-level instructions
server.js                          self-contained MCP server (stdio JSON-RPC 2.0)
skills/sonniss-audio/SKILL.md      connector task skill
README.md                          this file
```

## Tools

`sonniss_list_gdc2026_parts`, `sonniss_get_license_summary`, `sonniss_get_tracklist_reference`,
`sonniss_record_downloaded_part`, `sonniss_record_extracted_audio`, `sonniss_list_local_assets`.

## Guard rails

- **No downloader and no network code at all.**
- Only the five official primary URLs are ever returned; mirrors come from the official page.
- Recorded parts must sit under `.../gdc2026/archives/`, audio under `.../gdc2026/audio/`.
- Path containment with `realpath`; traversal and symlink escapes rejected.
- Recorded archives must carry a real `PK` ZIP signature — an HTML error page saved as `.zip` is
  refused.
- `confirm_recorded: true` is required on every write.
- Append-only, atomic, locked manifest with `schema_version`; corrupt manifests refused.
- Local SHA-256 only — never described as provider-verified.
- Audio entries always carry `ai_training_prohibited` and
  `standalone_redistribution_prohibited`.

## Licence summary (EULA v2.0, effective 27 August 2026)

Royalty-free, worldwide, non-exclusive; commercial use and modification allowed without attribution;
synchronisation in games and interactive projects allowed; finished projects may be sold. **Not
allowed:** selling the effects as they come, redistributing them as sound effects in any library or
pack, or **using them to train AI**. Files may be shared with team members on the project.

## Dependencies

**None.** Node built-ins only (tested on Node 26.4.0).

## Licence

Plugin code: project-internal. Sound effects: governed by the Sonniss #GameAudioGDC EULA v2.0.
Sonniss does not endorse this game and did not create it.
