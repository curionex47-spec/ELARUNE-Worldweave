# himesh-asset-library-skills

Standalone AndroidHarness **skills plugin** for the ELARUNE: THE WORLDWEAVE Godot project.

- **Plugin ID:** `himesh-asset-library-skills`
- **Version:** 1.0.0
- **Format:** `AndroidHarness`
- **Contents:** four operational skills
- **MCP server:** **none** — this plugin registers no server and no tools

## Why this is a separate plugin

The three connector plugins each ship one provider-specific skill alongside their MCP server. This
plugin packages the **complete operating guidance** separately, so it installs and works even when
no connector is installed. It is not a ZIP of loose Markdown: it is a normal AndroidHarness plugin
bundle with `plugin.json` at the root and a `skills/` directory the host discovers like any other
skill pack.

## The four skills

| Skill | Covers |
| --- | --- |
| `skills/polyhaven-assets/SKILL.md` | Poly Haven API discovery, search, metadata, variants, confirmed downloads, MD5 verification, API credit |
| `skills/ambientcg-assets/SKILL.md` | ambientCG v3 API, `include` semantics, categories/collections, variants, safe archives, map channels, local-vs-provider checksums |
| `skills/kenney-assets/SKILL.md` | Kenney's manual official-catalogue handoff, owner price/licence confirmation, guarded download, CC0 handling |
| `skills/asset-library-workflow/SKILL.md` | End-to-end orchestration: provider choice, approval, download, verification, extraction, import, visual review, Android budgets, status ladder |

Each skill is self-contained: purpose, when to use, prerequisites, exact tool schemas, safety
rules, step-by-step procedure, worked example, expected outputs, failure table, verified checklist
and licensing notes.

## Installation

Settings → **Coding** → **Plugins** → **Add/Discover** → choose this folder or
`exports/himesh-asset-library-skills.zip` → install at **project scope** → review → enable.

There is **no MCP approval step**, because this bundle declares no `mcp` block. After enabling, the
four skills become discoverable to the agent.

## Prerequisites and relationship to the connectors

The skills **load without any connector installed**. They describe how to use these tools:

| Tools | Provided by |
| --- | --- |
| `polyhaven_*` | `himesh-polyhaven-assets` |
| `ambientcg_*` | `himesh-ambientcg-assets` |
| `kenney_*` | `himesh-kenney-assets` |

Each connector is a separate install with its own MCP server approval. **If a connector is not
installed, enabled and approved, its tools do not exist** and the corresponding skill cannot execute
its procedures — every skill states this explicitly and describes the manual fallback.

Installing this skills plugin grants no network access, no filesystem access and no download
capability. It is documentation only.

## Contents

```
plugin.json
instructions.md
README.md
CHANGELOG.md
skills/polyhaven-assets/SKILL.md
skills/ambientcg-assets/SKILL.md
skills/kenney-assets/SKILL.md
skills/asset-library-workflow/SKILL.md
```

## Security

No API keys, tokens, personal data, binaries or third-party assets are included. The skills
contain documentation and example tool calls only. All downloads are performed by the connector
plugins, never by this bundle.

## Licensing

Plugin text: project-internal documentation. Provider licences (CC0 for Poly Haven assets,
ambientCG and Kenney; the Poly Haven **API** credit requirement) are described inside the skills
and must be honoured by the game.
