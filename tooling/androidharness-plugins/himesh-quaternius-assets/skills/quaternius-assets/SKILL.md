---
name: quaternius-assets
description: >
  Operate the Quaternius connector for the ELARUNE: THE WORLDWEAVE Godot project through its honest manual
  handoff: list the known official pack pages, open the chosen page in a browser, read the per-pack
  licence and price/tier, download with the site's own control, then record the pack with explicit
  licence and free-tier confirmation and a locally calculated checksum. Use when the project needs
  stylised low-poly models, nature kits, crops, animated animals or village architecture. Quaternius
  publishes no public API, so this connector makes no network requests and downloads nothing. Not for
  paid-tier or Patreon-only content, and not for claiming a library-wide licence.
---

# Quaternius connector — operating skill

**Requires the `himesh-quaternius-assets` connector plugin.** If the `quaternius_*` tools are absent,
see *Missing connector* below.

## The hard constraint

Quaternius has **no documented public API**. This connector contains **no network code**: no crawling,
no hidden endpoints, no scraping, no CDN enumeration. It is a handoff plus a provenance recorder.

## Tools

```
quaternius_list_recommended_packs  { category? }
quaternius_get_pack_details        { page_url, title?, licence?, tier?, formats?, notes? }
quaternius_get_download_handoff    { page_url }
quaternius_record_pack             { page_url, pack_name, licence,
                                     owner_confirmed_licence, owner_confirmed_free_tier,
                                     tier_confirmation, licence_file_name?, licence_file_path?,
                                     local_path?, formats?, intended_use?, stage?,
                                     godot_import_evidence?, scene_reference?, project_root? }
quaternius_record_manual_import    { page_url, pack_name, destination, confirm_import,
                                     licence?, intended_use?, project_root? }
```

## Workflow

1. `quaternius_list_recommended_packs` — choose only what this project needs. Do not take all five.
2. Open the pack page in a browser. Read the **licence panel** and the **price/tier**.
3. `quaternius_get_pack_details` — record what you saw. It validates the host and never fetches.
4. Use the page's **own Download control**. Never hand-build a file URL.
5. Inspect the licence `.txt` inside the downloaded archive.
6. Extract into `assets/external/quaternius/<pack_slug>/`.
7. `quaternius_record_manual_import` with `confirm_import: true`.
8. `quaternius_record_pack` with the licence confirmations and the exact licence string.

## The licence gate

`quaternius_record_pack` refuses unless:

- `owner_confirmed_licence: true`
- `owner_confirmed_free_tier: true`
- `licence` is the exact per-pack string
- `tier_confirmation` records what you actually saw

There is **no library-wide licence**. Packs may be **CC0** or **QAL**. QAL allows use, modification
and incorporation into commercial products without attribution, but forbids reselling or redistributing
the assets themselves as standalone assets or packs. A finished game is permitted.

Some packs expose a free Standard subset plus paid Source-kit/Patreon rewards. If the tier is paid,
**stop** — do not record it as free.

## Paths

```
assets/external/quaternius/<pack_slug>/
assets/external/quaternius/manifest.json
```

Containment is enforced with `realpath`; traversal, absolute paths and symlink escapes are rejected.

## Stage discipline

`owner_selected` → `pending_download` → `manually_downloaded` → `checksum_recorded` →
`safely_extracted` → `godot_imported` → `integrated_in_game`

A folder existing is not import. `godot_imported` needs `godot_import_evidence`;
`integrated_in_game` needs a `scene_reference`. Never claim a higher rung than the evidence supports.

## Missing connector

If `quaternius_*` tools are unavailable, the plugin is not installed, enabled or approved. Do not
fabricate results and do not scrape. Ask the owner to install it (Settings → Coding → Plugins,
project scope, then approve `node {plugin:root}/server.js`), or hand off: browse the official page,
download manually into `assets/external/quaternius/`, and record provenance by hand.

## Related

- `sonniss-audio` — the audio bundle connector
- `asset-library-workflow` — the full end-to-end pipeline and style rules
