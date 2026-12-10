# himesh-kenney-assets

AndroidHarness plugin — Kenney official-catalogue connector for the **ELARUNE: THE WORLDWEAVE**
Godot 4.7.2 project.

- **Plugin ID:** `himesh-kenney-assets`
- **Version:** 1.0.0
- **Format:** `AndroidHarness`
- **MCP server:** `himesh-kenney` → `node {plugin:root}/server.js`
- **Catalogue:** <https://kenney.nl/assets>
- **Licence info:** <https://kenney.nl/support>

## Access limitation (verified, not assumed)

Kenney publishes **no public API**, and `https://kenney.nl/robots.txt` disallows `/assets/`,
`/downloads/` and `/files/` for `User-agent: *` (and blocks AI crawlers entirely).

This plugin therefore **does not scrape or crawl**. It is a discovery-and-handoff connector:

- returns official catalogue URLs for a human to browse;
- records pack details and licence provenance;
- downloads **only** from an explicit `kenney.nl` URL the owner obtained in a browser.

Download capability is therefore reported as **"manual official-link handoff required"**, not as a
fully automated API download.

## Contents

```
plugin.json                        manifest (AndroidHarness schema)
instructions.md                    plugin-level instructions
server.js                          self-contained MCP server (stdio JSON-RPC 2.0)
skills/kenney-assets/SKILL.md      task skill
README.md                          this file
```

## Install

AndroidHarness → **Settings → Coding → Plugins → Add/Discover**, choose this folder (or the ZIP
from `../exports/`), install at **project scope**, review, enable, and approve the exact local
server command. See `../installation/INSTALLATION_GUIDE.md`.

## Tools

`kenney_search_packs`, `kenney_get_pack_details`, `kenney_get_download_link`,
`kenney_download_pack`, `kenney_record_license`.

Guard rails: non-kenney hosts rejected, cross-host redirects rejected, HTML/paywall responses
rejected, the paid All-in-1 bundle refused, 100 MiB per file, 250 MiB per run, atomic writes,
records in `assets/external/kenney/manifest.json`.

## Dependencies

**None.** Node built-ins plus global `fetch` (Node 18+; tested on Node 26.4.0).

## Test status (2026-12-10)

8 probe checks passed, 0 failed, **1 blocked by policy** (no pack download can be performed without
violating robots.txt). See `../installation/CONNECTOR_TEST_REPORT.md`.

## Licence

Plugin code: project-internal. Kenney game assets: CC0 / public domain (per Kenney). Credit is
optional; the Kenney logo must never be used as the game's logo.
