---
name: kenney-assets
description: >
  Discover free CC0 Kenney game assets and record their licence provenance for the ELARUNE: THE WORLDWEAVE
  project. Use when the project needs low-poly props, nature kits, furniture, buildings, UI packs,
  vehicles or audio, and when a free pack's licence and source must be recorded. Kenney publishes
  no public API and kenney.nl/robots.txt disallows automated access to /assets/, so this skill does
  NOT scrape: it hands off to the official catalogue in a browser and then downloads only from an
  explicit kenney.nl link the owner supplies. Not for the paid All-in-1 bundle, not for guessing
  download URLs, and not for bulk mirroring the catalogue.
---

# Kenney assets

Catalogue: <https://kenney.nl/assets> · Licence/support: <https://kenney.nl/support>

## The hard constraint

Kenney has **no public API**. Its `robots.txt` disallows `/assets/`, `/downloads/` and `/files/`
for `User-agent: *`, and blocks AI crawlers outright. Any tool that "searches Kenney" by fetching
pages is violating published terms.

So this connector is deliberately a **handoff**, not a scraper:

- `kenney_search_packs` returns the official catalogue URL plus a browsing hint. It sends no
  request to Kenney.
- `kenney_get_pack_details` records what you saw in the browser and returns
  `manual_verification_required` with `fetched: false`.
- `kenney_get_download_link` explains how to copy the official link; it never constructs one.
- `kenney_download_pack` performs a real download **only** from an explicit `kenney.nl` URL.

## Tools

```
kenney_search_packs     { query?, category? }
kenney_get_pack_details { page_url, title?, licence?, download_url?, format?, notes? }
kenney_get_download_link{ page_url }
kenney_download_pack    { download_url, pack_name, destination, confirm_download,
                          source_page?, licence?, max_bytes?, overwrite?, intended_use? }
kenney_record_license   { pack_name, page_url, licence?, download_url?, notes?, local_path? }
```

## Workflow

1. Open <https://kenney.nl/assets> in a browser and filter to **free** packs.
2. `kenney_get_pack_details` with the page URL and the facts you can see.
3. Click Download; copy the resulting `kenney.nl` URL.
4. `kenney_download_pack` with that URL, `confirm_download: true` and a relative destination.
5. If the pack was already downloaded by hand, use `kenney_record_license` instead.

## Guard rails you can rely on

- Non-`kenney.nl` hosts rejected; redirects to other hosts rejected.
- HTML/paywall responses rejected instead of being saved as a "zip".
- The paid **All-in-1** bundle is refused by name and URL.
- 100 MiB per file, 250 MiB per run, `.part` + atomic rename, no silent overwrite.

## Licence

- Kenney game assets are **CC0 / public domain**: commercial use allowed, attribution optional.
- Still read each pack's included `license.txt` — pack-specific notices win.
- Never use the Kenney logo as the game logo; never imply endorsement.
- Keep the pack's folder structure and licence files intact.
- Records append to `assets/external/kenney/manifest.json`.

## Art direction

Kenney low-poly kits suit a stylised world. Prioritise nature kits, survival/village props,
furniture, buildings, terrain, lamps, fences and ambience audio. Check scale and silhouette
against the Storybook Voxel Realism look before importing; reject packs that fight the world's proportions.
