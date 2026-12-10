# himesh-ambientcg-assets

AndroidHarness plugin — ambientCG (CC0) PBR asset connector for the **ELARUNE: THE WORLDWEAVE**
Godot 4.7.2 project.

- **Plugin ID:** `himesh-ambientcg-assets`
- **Version:** 1.0.0
- **Format:** `AndroidHarness`
- **MCP server:** `himesh-ambientcg` → `node {plugin:root}/server.js`
- **Upstream API:** <https://ambientCG.com/api/v3/> (documented, free)
- **Docs:** <https://docs.ambientcg.com/api/v3/>

## Contents

```
plugin.json                          manifest (AndroidHarness schema)
instructions.md                      plugin-level instructions
server.js                            self-contained MCP server (stdio JSON-RPC 2.0)
skills/ambientcg-assets/SKILL.md     task skill
README.md                            this file
```

## Install

AndroidHarness → **Settings → Coding → Plugins → Add/Discover**, choose this folder (or the ZIP
from `../exports/`), install at **project scope**, review, enable, and approve the exact local
server command. See `../installation/INSTALLATION_GUIDE.md`.

## Tools

`ambientcg_search_assets`, `ambientcg_get_asset`, `ambientcg_get_download_options`,
`ambientcg_download_asset`, `ambientcg_list_categories`, `ambientcg_list_collections`.

Downloads require `confirm_download: true`, land only in `assets/external/ambientcg/`, are capped at
100 MiB per file / 250 MiB per run, and are recorded in
`assets/external/ambientcg/manifest.json` with size and SHA-256.

## Dependencies

**None.** Node built-ins plus global `fetch` (Node 18+; tested on Node 26.4.0).

## Test status (2026-12-10)

11/11 probe checks passed against the live v3 API, including a real 2,906,408-byte download
(`Wood099_1K-JPG.zip`) and both discovery endpoints. See
`../installation/CONNECTOR_TEST_REPORT.md`.

## Licence

Plugin code: project-internal. ambientCG assets: CC0 (verify
<https://ambientcg.com/license>). No Patreon tier is required or ever charged.
