# External Asset Skills — instructions

Two **operational skills** for bringing additional third-party assets into the
**ELARUNE: THE WORLDWEAVE** Godot 4.7.2 project.

This plugin is **documentation only**. It registers **no MCP server**, **no tools** and requires
**no MCP approval**.

## What it gives the agent

| Skill | Use it when |
| --- | --- |
| `quaternius-assets` | You need stylised low-poly models: world kits, nature, crops, animals, village buildings |
| `sonniss-audio` | You need royalty-free SFX, ambience, foley or impacts from the GDC bundle |

## Critical dependency

The skills document these tool sets:

- `quaternius_*` → provided by **`himesh-quaternius-assets`**
- `sonniss_*` → provided by **`himesh-sonniss-audio`**

Each connector is a **separate plugin with its own MCP server approval**. This skills plugin does
**not** install them, enable them or grant any download capability.

If a tool set is missing, say so plainly, and either:

1. ask the owner to install and approve that connector, or
2. fall back to the manual handoff each skill describes (owner downloads into
   `assets/external/<provider>/`; the agent records provenance by hand).

Never fabricate a tool result and never scrape a provider site to substitute for a missing connector.

## The two non-negotiable positions

### Quaternius — there is no API, and no library-wide licence

No documented public API exists. The connector makes **no network requests**. Packs may be **CC0** or
**the Quaternius Asset License (QAL)**. The per-pack details panel and the licence `.txt` inside the
download are the authority. Recording an acquisition requires explicit confirmation of the exact
licence **and** that the selected tier is free. QAL forbids redistributing the assets as standalone
assets or packs; shipping them inside the finished game is permitted.

### Sonniss — no AI training, ever

The **#GameAudioGDC EULA v2.0** (effective 27 August 2026) expressly prohibits using the effects to
train, develop or enhance AI technologies, including sound-generation models. The agent must never
upload audio to an AI service, build embeddings from sound, or run AI sound recognition. Filenames and
ordinary metadata only. The effects also may not be redistributed as sound effects, sold "as they
come", or committed to a public repository.

## Non-negotiable rules these skills enforce

- Downloads go only to `assets/external/quaternius/` or `assets/external/sonniss/` inside this project.
- No connector downloads a multi-gigabyte Sonniss archive; the 100 MiB / 250 MiB caps stand.
- A locally calculated checksum is never described as provider-verified.
- Archives are inspected and extracted in a staging directory; nothing from an archive is executed.
- An asset is never marked "imported" merely because a file downloaded.
- The shipped game contains all assets locally and makes no runtime network calls.
- No API keys, tokens or credentials belong in this project.

## Scope

These skills concern **assets**, not game production. They do not authorise creating scenes,
gameplay or world content, and they do not change `project.godot`.
