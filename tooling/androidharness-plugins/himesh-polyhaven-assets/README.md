# himesh-polyhaven-assets

AndroidHarness plugin — Poly Haven (CC0) asset connector for the **ELARUNE: THE WORLDWEAVE**
Godot 4.7.2 project.

- **Plugin ID:** `himesh-polyhaven-assets`
- **Version:** 1.0.0
- **Format:** `AndroidHarness`
- **MCP server:** `himesh-polyhaven` → `node {plugin:root}/server.js`
- **Upstream API:** <https://api.polyhaven.com> (free, no key)
- **API terms:** <https://polyhaven.com/our-api>

## Contents

```
plugin.json                          manifest (AndroidHarness schema)
instructions.md                      plugin-level instructions
server.js                            self-contained MCP server (stdio JSON-RPC 2.0)
skills/polyhaven-assets/SKILL.md     task skill
README.md                            this file
```

## Install

AndroidHarness → **Settings → Coding → Plugins → Add/Discover**, choose this folder (or the ZIP
from `../exports/`), install at **project scope**, review, enable, and approve the exact local
server command. See `../installation/INSTALLATION_GUIDE.md`.

## Tools

`polyhaven_search_assets`, `polyhaven_get_asset`, `polyhaven_get_download_options`,
`polyhaven_download_asset`, `polyhaven_list_categories`.

Downloads require `confirm_download: true`, land only in `assets/external/polyhaven/`, are capped at
100 MiB per file / 250 MiB per run, are MD5-verified against the API, and are recorded in
`assets/external/polyhaven/manifest.json`.

## Dependencies

**None.** Node built-ins plus global `fetch` (Node 18+; tested on Node 26.4.0). The plugin manager
does not install server dependencies, and none are needed.

## Test status (2026-12-10)

10/10 probe checks passed against the live API, including a real 647,343-byte download whose MD5
matched the API. See `../installation/CONNECTOR_TEST_REPORT.md`.

## Licence

Plugin code: project-internal. Poly Haven asset content: CC0. **The live API requires a
"Powered by Poly Haven" credit in the product.**
