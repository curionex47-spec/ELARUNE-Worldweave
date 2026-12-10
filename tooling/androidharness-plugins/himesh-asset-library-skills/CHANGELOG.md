# Changelog — himesh-asset-library-skills

## 1.0.0 — 2026-12-10

Initial release. A standalone AndroidHarness **skills** plugin (no MCP server) for the Himesh &
Lara Godot project.

### Added

- `skills/polyhaven-assets/SKILL.md` — Poly Haven connector operations: search, metadata, file
  variants, mobile resolution policy, confirmed downloads, MD5 verification against the API,
  provenance recording, and the mandatory "Powered by Poly Haven" API credit.
- `skills/ambientcg-assets/SKILL.md` — ambientCG v3 operations: search, `include` semantics
  (`title`, `tags`, `previews`, `downloads` only), categories and collections, variant selection,
  safe archive handling, correct PBR map-channel assignment, and the distinction between a locally
  calculated SHA-256 and a provider-published checksum.
- `skills/kenney-assets/SKILL.md` — Kenney manual official-catalogue handoff: owner price and
  licence confirmation, guarded download from an official `kenney.nl` URL, paid All-in-1 refusal,
  and explicit statements that no automated search, scraping or price verification exists.
- `skills/asset-library-workflow/SKILL.md` — end-to-end orchestration: provider selection,
  shortlist and metadata, owner approval, download, integrity check, safe extraction, Godot import,
  visual review, Android performance budgets, the
  downloaded → verified → extracted → imported → integrated ladder, offline runtime and secrets
  rules, and manual fallbacks.
- `instructions.md` — plugin-level orientation and the connector-dependency caveat.
- `README.md` — install steps, skill inventory, prerequisites and security notes.

### Notes

- Registers **no** MCP server and **no** tools. Download capability comes only from the three
  separate connector plugins.
- Contains no API keys, tokens, binaries or third-party assets.
- Schema verified against installed AndroidHarness skill-bearing plugins that use the same
  `skills: ["skills"]` layout with no `mcp` block.
