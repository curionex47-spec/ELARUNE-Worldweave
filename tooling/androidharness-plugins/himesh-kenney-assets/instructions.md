# Kenney Asset Connector — instructions

Discovery, licence recording and guarded download assistance for **Kenney** (kenney.nl) free CC0
game assets, for the **ELARUNE: THE WORLDWEAVE** Godot 4.7.2 project.

## Read this first — the access limitation

**Kenney publishes no public API.** This was verified; nothing here invents one.

Kenney's `robots.txt` (https://kenney.nl/robots.txt, checked 2026-12-10) states:

```
User-agent: *
Disallow: /assets/
Disallow: /downloads/
Disallow: /files/
```

It also disallows GPTBot, ClaudeBot, CCBot, PerplexityBot and other AI crawlers entirely
(`Disallow: /`).

**Consequence:** this plugin does **not** crawl, scrape or parse the Kenney catalogue. Automated
access to `/assets/` would violate the published terms. That is why no tool here returns a
scraped result set or a guessed download URL.

## What it provides

A local MCP server (`himesh-kenney`, launched as `node {plugin:root}/server.js`) with five tools:

| Tool | Purpose |
| --- | --- |
| `kenney_search_packs` | Returns the official catalogue URL(s) plus a browsing hint. Makes no request to Kenney. |
| `kenney_get_pack_details` | Records pack facts the owner read in a browser; returns `manual_verification_required`. |
| `kenney_get_download_link` | Explains the manual handoff. Never guesses or constructs a link. |
| `kenney_download_pack` | Downloads a **free** pack from an explicit official `kenney.nl` URL. Requires `confirm_download: true`. |
| `kenney_record_license` | Writes a licence/provenance record without downloading. |

## The supported workflow

1. **Browse in the browser.** Open https://kenney.nl/assets and use the site's own search/filters.
   Pick a **free** pack — never the paid "All-in-1" bundle.
2. **Record it.** `kenney_get_pack_details` with the official page URL, and whatever the page
   states: title, licence, published formats.
3. **Get the link manually.** Click the page's Download button and copy the resulting
   `kenney.nl` URL.
4. **Download it deliberately.** `kenney_download_pack` with that URL, `confirm_download: true`,
   a relative destination and the source page.
5. **Or record only.** `kenney_record_license` if the pack was already obtained by hand.

## Download guard rails

- Only `https://kenney.nl` and `https://www.kenney.nl` are accepted. Any other host is rejected.
- A redirect to a non-official host is rejected.
- An HTML response (login page, paywall, error page) is rejected instead of being saved.
- The paid **All-in-1** bundle is refused automatically by name and URL.
- 100 MiB single-file cap; 250 MiB per-run cap; `.part` temp file; atomic rename; no overwrite
  without `overwrite: true`.

## Destination

```
<project>/assets/external/kenney/
```

Relative paths only, e.g. `packs/nature-kit.zip`. Path traversal and symlink escapes are rejected.
Set `KENNEY_PROJECT_ROOT` if auto-detection fails.

## Licence

- Kenney's game assets are **CC0 / public domain** — commercial use allowed, attribution optional.
- Still open each pack's included `license.txt`/readme and follow any pack-specific notice.
- Never use the Kenney logo as the game's logo, and never imply Kenney endorses this game.
- Prefer keeping the pack's original folder structure and licence files intact.
- Records land in `assets/external/kenney/manifest.json`.

## Art direction guard

Kenney packs are low-poly and often fit a stylised game well. Prioritise village and nature
vocabulary: nature kits, survival props, furniture, buildings, terrain, lamps, fences, paths,
audio for ambience. Check the polycount and texture style against the Storybook Voxel Realism look before
importing — a pack whose proportions fight the world should be rejected rather than forced in.
