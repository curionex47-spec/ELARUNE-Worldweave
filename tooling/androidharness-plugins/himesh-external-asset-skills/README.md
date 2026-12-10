# himesh-external-asset-skills

AndroidHarness plugin — **skill-only** pack adding two operational skills for the
**ELARUNE: THE WORLDWEAVE** Godot 4.7.2 project.

- **Plugin ID:** `himesh-external-asset-skills`
- **Version:** 1.0.0
- **Format:** `AndroidHarness`
- **MCP server:** **none** — this plugin registers no tools and needs no approval

## Why a separate plugin

The existing `himesh-asset-library-skills` bundle already carries `polyhaven-assets`,
`ambientcg-assets`, `kenney-assets` and `asset-library-workflow`. It is **not modified** here. This is
an additional, independent skill-only plugin so the new sources can be added or removed without
touching that bundle.

## Contents

```
plugin.json                              manifest (no "mcp" block)
instructions.md                          plugin-level instructions
README.md                                this file
skills/quaternius-assets/SKILL.md        Quaternius operations
skills/sonniss-audio/SKILL.md            Sonniss operations
```

## Skills

| Skill | Covers |
| --- | --- |
| `quaternius-assets` | Known official pack pages, per-pack licence gate, manual handoff, stage discipline |
| `sonniss-audio` | Five official part URLs, EULA v2.0 restrictions, no-download provenance, AI prohibition |

Both are fully qualified as `himesh-external-asset-skills:quaternius-assets` and
`himesh-external-asset-skills:sonniss-audio`.

## Dependency

These skills **document** connector tools owned by separate plugins:

- `quaternius_*` → `himesh-quaternius-assets`
- `sonniss_*` → `himesh-sonniss-audio`

This pack neither installs nor enables them. If the tools are absent, the skills' manual fallback
applies.

## Dependencies

**None.** Documentation only.

## Licence

Plugin code: project-internal. Asset licences are per-source and documented in the skills: Quaternius
packs are CC0 or QAL; Sonniss audio is under the #GameAudioGDC EULA v2.0.
