# himesh-quaternius-assets

AndroidHarness plugin — Quaternius official-catalogue connector for the **ELARUNE: THE WORLDWEAVE**
Godot 4.7.2 project.

- **Plugin ID:** `himesh-quaternius-assets`
- **Version:** 1.0.0
- **Format:** `AndroidHarness`
- **MCP server:** `himesh-quaternius` → `node {plugin:root}/server.js`
- **Project root env:** `QUATERNIUS_PROJECT_ROOT`
- **Catalogue:** <https://quaternius.com/>
- **FAQ:** <https://quaternius.com/faq.html>
- **Licence:** <https://quaternius.com/license.html>

## Access limitation (verified, not assumed)

Quaternius publishes **no documented public API**. This plugin therefore makes **no network requests
at all** and contains no fetcher. It is a discovery-and-handoff connector:

- presents known official pack pages for a human to open;
- validates that any supplied pack URL is on `quaternius.com`;
- records owner-observed licence/tier facts and legality confirmations;
- records packs the owner downloaded and placed in the project.

Download capability is reported as **"manual official handoff required"**, not as an API download.

## Contents

```
plugin.json                          manifest (AndroidHarness schema)
instructions.md                      plugin-level instructions
server.js                            self-contained MCP server (stdio JSON-RPC 2.0)
skills/quaternius-assets/SKILL.md    connector task skill
README.md                            this file
```

## Tools

`quaternius_list_recommended_packs`, `quaternius_get_pack_details`,
`quaternius_get_download_handoff`, `quaternius_record_pack`, `quaternius_record_manual_import`.

## Guard rails

- Only `quaternius.com` / `www.quaternius.com` https page URLs accepted.
- Recording an acquisition requires `owner_confirmed_licence` **and**
  `owner_confirmed_free_tier` to be exactly `true`.
- Path containment via `realpath`; traversal and symlink escapes rejected.
- Append-only, atomic, locked manifest; corrupt manifests refused.
- Local SHA-256 only — never described as provider-verified.
- Informational only: no pack is ever downloaded automatically.

## Dependencies

**None.** Node built-ins only (tested on Node 26.4.0).

## Recommended packs

Cube World Kit · Stylized Nature MegaKit · Ultimate Crops Pack · Ultimate Animated Animal Pack ·
Medieval Village Pack. Presented as a shortlist — download only what the project needs.

## Licence

Plugin code: project-internal. Pack content: per-pack, **CC0 or QAL**. Quaternius does not endorse
this game and did not create it.
