# Quaternius Asset Connector — instructions

Owner-assisted integration of **Quaternius** stylised 3D model packs into the
**ELARUNE: THE WORLDWEAVE** Godot 4.7.2 project.

## Read this first — there is no API

Quaternius publishes **no documented public API**. This connector therefore contains **no network
code at all**. It does not crawl the catalogue, call hidden endpoints, scrape at scale, or enumerate
download/CDN URLs. Any tool that claimed to "search Quaternius" by fetching pages would be inventing
a capability that does not exist.

What it *is*:

- a **discovery list** of known official pack pages you open in a browser;
- a **licence gate** that refuses to record an acquisition without explicit per-pack confirmation;
- a **provenance recorder** for packs you downloaded and placed yourself.

## Tools

| Tool | Purpose | Writes files? |
| --- | --- | --- |
| `quaternius_list_recommended_packs` | Known official pack pages + what each is for | No |
| `quaternius_get_pack_details` | Validate a pack URL and record owner-observed facts | No |
| `quaternius_get_download_handoff` | Instructions for the site's own Download control | No |
| `quaternius_record_pack` | Record a confirmed acquisition with licence evidence | Yes (manifest) |
| `quaternius_record_manual_import` | Record a pack already placed in the project | Yes (manifest) |

## The licence gate is not optional

`quaternius_record_pack` **refuses** unless all of these are true:

- `owner_confirmed_licence: true` — you read and accept the exact per-pack licence;
- `owner_confirmed_free_tier: true` — you confirmed on the official page that the selected tier is
  free, not paid or Patreon-only;
- `licence` — the exact licence string for *this* pack;
- `tier_confirmation` — what you actually saw about price/tier.

There is **no library-wide licence**. Packs may be **CC0** or the **Quaternius Asset License (QAL)**.
The details panel and the licence `.txt` inside the download are the authority. QAL permits use in a
finished game but forbids reselling or redistributing the assets as standalone assets or packs.

## Working order

1. `quaternius_list_recommended_packs` — pick only the packs this project needs.
2. Open the pack page in a browser; read the licence panel and the price/tier.
3. Use the page's **own Download control**. Do not construct a file URL by hand.
4. Inspect the licence `.txt` inside the archive.
5. Place files under `assets/external/quaternius/<pack_slug>/`.
6. `quaternius_record_manual_import` with `confirm_import: true` — computes file count, bytes and
   licence-file SHA-256.
7. `quaternius_record_pack` with the licence confirmations and the exact licence string.

## Paths

Writes are confined to:

```
<project>/assets/external/quaternius/
<project>/assets/external/quaternius/manifest.json
```

`QUATERNIUS_PROJECT_ROOT` is declared inside the MCP server declaration in `plugin.json`. A
`project_root` argument overrides it. Absolute paths, `../` traversal and symlink escapes are
rejected with `realpath` checks.

## Checksums and honesty

Every SHA-256 is **locally calculated**. Quaternius publishes no per-file hash in this integration,
so a digest is **never** labelled provider-verified. `hash_verified` is always `false` and carries a
`checksum_note`.

## Stage vocabulary

`owner_selected` → `pending_download` → `manually_downloaded` → `checksum_recorded` →
`safely_extracted` → `godot_imported` → `integrated_in_game`

A folder existing is **not** proof of import. `godot_imported` requires `godot_import_evidence`;
`integrated_in_game` requires a `scene_reference`.

## Failure handling

- Non-`quaternius.com` hosts are rejected outright.
- Corrupt or unexpected manifests are **refused**, never overwritten.
- Manifests are append-only and written atomically under a lock.
- If a pack turns out to be paid-only, stop: do not record it as free.

## Scope

This plugin concerns **asset acquisition**. It does not create scenes, gameplay or world content,
and it does not change `project.godot`.
