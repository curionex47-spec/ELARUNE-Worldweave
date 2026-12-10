# Asset Library Skills — instructions

This plugin adds **operating guidance** for bringing third-party assets into the ELARUNE: THE WORLDWEAVE
Godot project. It is documentation only: it registers no MCP server and no tools.

## What it gives the agent

Four skills, discoverable like any other skill pack:

| Skill | Use it when |
| --- | --- |
| `polyhaven-assets` | You need an HDRI, a single believable material, or a reference model |
| `ambientcg-assets` | You need a full tiling PBR stack or correct map-channel assignment |
| `kenney-assets` | You need stylised low-poly kits, props, UI or audio |
| `asset-library-workflow` | You are bringing any outside asset into the game, end to end |

`asset-library-workflow` is the entry point for non-trivial requests; the three provider skills are
the deep references it points to.

## Critical dependency

The skills document these tool sets:

- `polyhaven_*` → provided by **`himesh-polyhaven-assets`**
- `ambientcg_*` → provided by **`himesh-ambientcg-assets`**
- `kenney_*` → provided by **`himesh-kenney-assets`**

Each connector is a **separate plugin with its own MCP server approval**. This skills plugin does
**not** install them, enable them or grant any download capability.

If a tool set is missing, the corresponding provider is unavailable. Say so plainly, and either:

1. ask the owner to install, enable and approve that connector, or
2. fall back to the manual handoff each skill describes (owner downloads into
   `assets/external/<provider>/`; the agent records provenance by hand).

Never fabricate a tool result and never scrape a provider site to substitute for a missing
connector.

## Non-negotiable rules these skills enforce

- Downloads go only to `assets/external/<provider>/` inside this project.
- Every download requires explicit confirmation (`confirm_download: true`).
- Kenney additionally requires `owner_confirmed_free: true` and a `price_confirmation` statement,
  because automatic price verification is impossible there.
- A locally calculated checksum is never described as provider-verified.
- Archives are inspected and extracted in a staging directory; nothing from an archive is executed.
- An asset is never marked "imported" merely because it downloaded.
- The shipped game contains all assets locally and makes no runtime network calls.
- No API keys, tokens or credentials belong in this project.

## Scope

These skills concern **assets**, not game production. They do not authorise creating scenes,
gameplay systems or world content, and they do not change `project.godot`.
