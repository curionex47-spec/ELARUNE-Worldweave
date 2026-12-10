# Skills Plugin Report — `himesh-asset-library-skills`

**Date:** 2026-12-10 · **Version:** 1.0.0 · **Bundle:** `exports/himesh-asset-library-skills.zip`

## 1. What was missing and what now exists

The three connector ZIPs each shipped **one** provider skill (415–489 words) next to their MCP
server. That is a per-plugin convenience, not a complete skills deliverable.

This pass adds a **fourth, independent, installable AndroidHarness plugin** containing four full
operational skills. It is a real plugin bundle — `plugin.json` at the archive root, a `skills/`
directory the host discovers — not a ZIP of loose Markdown, and not a container for the other
bundles.

## 2. Is a skill-only plugin actually supported here?

**Yes — verified from the installed plugin store, not assumed.**

Installed AndroidHarness plugins with **no `mcp` key** (skill-only, and working):

```
router            | format=Claude Code marketplace plugin | skills=["router"]
agentic-bundle-indie-game-dev | skills=["skills"]
gamedev           | skills=["skills/..." , ...]
godot             | skills=["skills/godot/godot-export", ...]
```

Two supported `skills` layouts were observed:

1. **Directory containing skill folders** — `"skills": ["skills"]` with
   `skills/<name>/SKILL.md` (used by `agentic-bundle-indie-game-dev` and by this plugin).
2. **Explicit skill directories** — `"skills": ["skills/godot/godot-export", …]`.

Skill files require YAML frontmatter with `name` and `description`, as seen in every installed
`SKILL.md`. This plugin follows layout 1, the same one the three connector plugins already use.

**Conclusion:** the fourth ZIP is a genuine installable plugin, not a mislabelled archive. It
declares **no** `mcp` block, so it will not request an MCP command approval and registers no fake
server or dummy tool.

## 3. Skill inventory (substantive, measured)

| Skill | Words | Lines | `##` sections |
| --- | --- | --- | --- |
| `skills/polyhaven-assets/SKILL.md` | 1,415 | 213 | 14 |
| `skills/ambientcg-assets/SKILL.md` | 1,486 | 233 | 16 |
| `skills/kenney-assets/SKILL.md` | 1,288 | 207 | 13 |
| `skills/asset-library-workflow/SKILL.md` | 1,894 | 250 | 14 |
| **Total** | **6,083** | **903** | **57** |

Every skill carries: purpose, when to use (and when not to), prerequisites table, exact tool
reference with argument schemas, safety rules, numbered procedure, worked example with real
argument values, expected outputs, failure table, verification checklist, licensing/provenance
notes, and a "missing connector" fallback. None is a stub.

### polyhaven-assets
Covers live-API discovery, type/category filtering, metadata, variant selection across
`file_kind`/`resolution`/`format`, mobile resolution policy (1k default, 2k hero, never 8k),
confirmed downloads, MD5 verification against the API, destination rules, manifest recording, and
the mandatory **"Powered by Poly Haven"** API credit — explicitly distinguished from the CC0 asset
licence.

### ambientcg-assets
Covers API v3 discovery, the `include` restriction (`title`, `tags`, `previews`, `downloads` only),
pagination by `offset`, categories/collections, variant `attributes` strings, confirmed downloads,
**safe archive handling** (staging, entry inspection, never execute), a PBR map-channel table, and
an explicit statement that a locally calculated SHA-256 is **not** a provider-published checksum.

### kenney-assets
Documents the manual official-catalogue workflow end to end and states plainly, in a table, that
"I searched Kenney", "I verified it is free", "I found the link" and "Kenney has an API" are all
**false**. Covers owner price/licence confirmation (`owner_confirmed_free`, `price_confirmation`),
the All-in-1 refusal, host/redirect guards, and CC0 handling. Never invents a URL, id or endpoint.

### asset-library-workflow
The orchestration skill: provider selection matrix, the 12-step pipeline (request → search →
shortlist → metadata → owner approval → download → integrity → safe extraction → Godot import →
visual review → Android performance → manifest update), the
**downloaded → verified → extracted → imported → integrated** ladder with proof required at each
rung, voxel/hybrid art-direction rules, mobile budgets (resolution, unique materials, draw calls,
audio), retry/duplicate/overwrite policy, offline-runtime and no-secrets rules, attribution table,
and a manual fallback when a connector is missing.

## 4. Independence

- Four skills load **without any connector installed**.
- The plugin states repeatedly, and correctly, that `polyhaven_*`, `ambientcg_*` and `kenney_*`
  tools exist **only** when the corresponding connector plugin is installed, enabled and approved.
- Every skill includes a "missing connector" section describing the manual handoff instead of
  fabricating tool results.

## 5. Manifest

```json
{
  "name": "himesh-asset-library-skills",
  "version": "1.0.0",
  "description": "… four operational skills … contains no MCP server …",
  "format": "AndroidHarness",
  "author": "Himesh & Lara project",
  "homepage": "https://polyhaven.com/our-api",
  "instructions": ["instructions.md"],
  "skills": ["skills"]
}
```

Validation (`package.py`): no unknown fields; `name` matches the folder; `format` is
`AndroidHarness`; `instructions.md` exists; `skills` resolves; all four skills have valid
frontmatter; no `mcp` block; `plugin.json` at the ZIP root; byte-for-byte parity with the source.
**0 problems.**

## 6. Bundle contents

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

8 entries · 23,721 bytes ·
SHA-256 `cf3bccc1b1d7eac6974db0871e9cbbff4432e2f7f7260b5cdaccfb860db75da5`

No API keys, tokens, personal data, binaries or downloaded third-party assets. The bundle contains
documentation only.

## 7. Installation

Settings → **Coding** → **Plugins** → **Add/Discover** → `exports/himesh-asset-library-skills.zip`
→ install at **project scope** → review → enable.

**No MCP approval step**, because there is no server. Installation itself was **not** performed by
the agent.

## 8. What is *not* claimed

- The skills have **not** been loaded by the AndroidHarness host. That requires installation.
- Whether the host ranks or surfaces these skills favourably is untested.
- The skills describe connector behaviour validated in this project; they are not a guarantee that
  a future provider API change will keep working.

## 9. Related deliverables

- `CONNECTOR_HARDENING_REPORT.md` — the hardening pass on the three MCP servers
- `INSTALLATION_GUIDE.md` — per-plugin install and approval steps
- `ASSET_MANIFEST_SCHEMA.md` — provenance record format shared by all providers

## 10. Duplicate skill names across plugins — evidence and resolution

**Question:** three connector plugins each ship a short provider skill, and this plugin ships three
longer skills with the *same leaf names*. Do they collide, shadow, or override?

**Answer: no. AndroidHarness namespaces plugin skills by the plugin's manifest `name`, so the same
leaf name in two different plugins resolves to two distinct entries.** No rename is required, and
no skill declaration was changed.

### Evidence 1 — duplicate leaf names are widespread and coexist already

The installed plugin store contains **1,015 `SKILL.md` files**, with many repeated folder names
across packages — e.g. `2d-games`, `3d-games`, `3d-metal-material`, `3d-construction-sequence` each
appear in more than one package. If leaf names collided, most of the catalogue could not load.

### Evidence 2 — display names carry a namespace prefix

Skills provided by plugins are exposed as `namespace:leaf`, while built-ins appear unprefixed
(`android-build`, `git`, `web-docs`, `doctor`). The available-skills catalogue contains, verbatim:

```
godot:godot-export          AND  gamedev:godot-export
disciplines:physics-tuning  AND  gamedev:physics-tuning
disciplines:game-ai         AND  gamedev:game-ai
genres:platformer           AND  gamedev:platformer
```

The same leaf name under two namespaces is live on this device right now.

### Evidence 3 — the namespace is the plugin's manifest `name`

Measured by mapping each installed package's `plugin.json` to the path it declares:

| Manifest `name` | Declared skill path | Exposed namespace |
| --- | --- | --- |
| `godot` | `skills/godot/godot-gdscript` | `godot:` |
| `gamedev` | `router` | `gamedev:` |
| `disciplines` | `skills/disciplines/create-game-assets` | `disciplines:` |
| `genres` | `skills/genres/platformer` | `genres:` |
| `agentic-bundle-indie-game-dev` | `skills` | `agentic-bundle-indie-game-dev:` |
| `skills` | `agent-skills/3d/3d-cloth-material` | `skills:` |

The namespace follows the **manifest name**, not the internal folder path — which is why
`godot` can hold `skills/godot/…` and `gamedev` can hold a bare `router` path and still be
distinguishable.

### Consequence for this project

| Plugin | Skills resolve as |
| --- | --- |
| `himesh-polyhaven-assets` | `himesh-polyhaven-assets:polyhaven-assets` |
| `himesh-ambientcg-assets` | `himesh-ambientcg-assets:ambientcg-assets` |
| `himesh-kenney-assets` | `himesh-kenney-assets:kenney-assets` |
| `himesh-asset-library-skills` | `himesh-asset-library-skills:polyhaven-assets`, `:ambientcg-assets`, `:kenney-assets`, `:asset-library-workflow` |

All four full skills remain available under their own namespace. Connector-bundled skills are short
provider-specific references (415–489 words); the full skills are the operational guides
(1,288–1,894 words). They complement rather than override each other.

**Caveat worth recording:** two installed packages are both literally named `skills`. Two plugins
sharing the *same* manifest name would map to the same namespace and could collide. All four
plugins here have unique names, so this does not apply — but do not rename a future plugin to an
existing name.

**Not verified:** that the host lists these namespaces correctly *after installation*. Nothing is
installed yet; this is schema-level evidence, not a post-install observation. It is re-checked in
the owner's fresh-run verification step.

