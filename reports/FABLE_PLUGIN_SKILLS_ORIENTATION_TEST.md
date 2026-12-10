# ELARUNE: THE WORLDWEAVE — Fable 5.2 Plugin & Skills Orientation Test

**Report date:** 2026-12-10
**Agent:** Claude Fable 5.2 (this run reports model id `deepseek/deepseek-v4.1-flash-1017-free` via a custom endpoint — see note in §E)
**Project:** HimeshLara_Offline3D_Godot — `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot`
**Engine:** Godot 4.7.2, GDScript, Mobile renderer
**Mode:** Read-only orientation. No scenes, scripts, resources, settings, assets, manifests or plugin configuration were created or modified.

**Bottom line:** all five asset connectors are live and callable, all eleven relevant skills are discoverable, and every read-only probe returned real data. Two things remain unproven and are called out honestly: the connectors' write-side project-root resolution (§E-1), and the Godot CLI itself is not present on this shell's PATH (§E-6).

---

## A. Detected plugins and exact available tools

Five provider MCP servers are attached to this run. All five responded successfully to at least one call.

| Provider | MCP server id | Tools | Verified callable |
|---|---|---:|---|
| Poly Haven | `himesh-polyhaven` | 5 | yes |
| ambientCG | `himesh-ambientcg` | 6 | yes |
| Kenney | `himesh-kenney` | 5 | yes |
| Quaternius | `himesh-quaternius` | 5 | yes |
| Sonniss | `himesh-sonniss` | 6 | yes |
| **Total** | | **27** | |

### Exact tool names

**Poly Haven (5)** — `polyhaven_search_assets`, `polyhaven_get_asset`, `polyhaven_get_download_options`, `polyhaven_download_asset`, `polyhaven_list_categories`

**ambientCG (6)** — `ambientcg_search_assets`, `ambientcg_get_asset`, `ambientcg_get_download_options`, `ambientcg_download_asset`, `ambientcg_list_categories`, `ambientcg_list_collections`

**Kenney (5)** — `kenney_search_packs`, `kenney_get_pack_details`, `kenney_get_download_link`, `kenney_download_pack`, `kenney_record_license`

**Quaternius (5)** — `quaternius_list_recommended_packs`, `quaternius_get_pack_details`, `quaternius_get_download_handoff`, `quaternius_record_pack`, `quaternius_record_manual_import`

**Sonniss (6)** — `sonniss_list_gdc2026_parts`, `sonniss_get_license_summary`, `sonniss_get_tracklist_reference`, `sonniss_list_local_assets`, `sonniss_record_downloaded_part`, `sonniss_record_extracted_audio`

### Installed plugin records (from `app_plugins list`)

| Plugin | Version | Scope | State |
|---|---|---|---|
| himesh-polyhaven-assets | 1.1.0 | Global | on, auto-update |
| himesh-polyhaven-assets | 1.1.0 | Project | on, auto-update |
| himesh-ambientcg-assets | 1.0.0 | Global | on, auto-update |
| himesh-ambientcg-assets | 1.1.0 | Project | on, auto-update |
| himesh-kenney-assets | 1.0.0 | Global | on, auto-update |
| himesh-kenney-assets | 1.1.0 | Project | on, auto-update |
| himesh-quaternius-assets | 1.0.0 | Project | on, auto-update |
| himesh-sonniss-audio | 1.0.0 | Project | on, auto-update |
| himesh-asset-library-skills | 1.0.0 | Global + Project | on |
| himesh-external-asset-skills | 1.0.0 | Project | on |

**Observation:** ambientCG and Kenney each have a 1.0.0 global copy *and* a 1.1.0 project copy both enabled. Only one MCP namespace per provider is live and the skill catalogue de-duplicates correctly, so there is no visible functional conflict — but the 1.0.0 builds are the pre-fix generation. See §E-2.

---

## B. Detected skills and their qualified names

**Eleven relevant skills are discoverable.** They exist in two tiers, which is intentional: a concise connector-bundled version and a fuller standalone version.

### Full standalone (preferred for depth) — 6

- `himesh-asset-library-skills:asset-library-workflow` — the orchestrator
- `himesh-asset-library-skills:polyhaven-assets`
- `himesh-asset-library-skills:ambientcg-assets`
- `himesh-asset-library-skills:kenney-assets`
- `himesh-external-asset-skills:quaternius-assets`
- `himesh-external-asset-skills:sonniss-audio`

### Connector-bundled concise — 5

- `himesh-polyhaven-assets:polyhaven-assets`
- `himesh-ambientcg-assets:ambientcg-assets`
- `himesh-kenney-assets:kenney-assets`
- `himesh-quaternius-assets:quaternius-assets`
- `himesh-sonniss-audio:sonniss-audio`

**Count:** 11 total — 6 full standalone (5 provider skills + the `asset-library-workflow` orchestrator) + 5 concise connector-bundled.

### Verified by loading, not by assumption

`himesh-asset-library-skills:asset-library-workflow` was loaded in full and returned its complete 14-section body (provider selection matrix, 12-step pipeline, `downloaded → verified → extracted → imported → integrated` ladder, art-direction guard, mobile budget table, attribution obligations, missing-connector fallback). Its backing folder resolved to a real installed package path, which is direct evidence the skill is installed rather than merely catalogued.

On disk there are **19 `SKILL.md` files** matching these names — the extra copies come from the duplicate global/project installs. The catalogue exposes 11 distinct qualified names after de-duplication. This is consistent, not broken.

### Also present but not needed for asset work

The `godot:*` family (`godot-nodes-scenes`, `godot-gdscript`, `godot-3d-essentials`, `godot-physics`, `godot-shaders`, `godot-animation`, `godot-resources`, `godot-ui-control`, `godot-export`, `godot-gdscript-headless-testing`, `godot-audio`, `godot-tilemap`, `godot-signals-groups`, `godot-multiplayer`), plus `gamedev:*`, `genres:*`, `disciplines:*`, `router`. These are the right skills for Production Step 1 onward; they were not loaded during this test.

---

## C. Read-only tests performed and their actual results

| # | Call | Actual result |
|---|---|---|
| 1 | `polyhaven_list_categories {type: textures}` | `count: 55` categories returned — includes `wood`, `raw wood`, `bark`, `rock`, `roofing`, `plaster`, `terrain`, `wall`, `cobblestone`, `tiles`, `snow`, `sand`, plus six `collection:` groups. `count` is `null` per category (the API does not return per-category totals through this endpoint). |
| 2 | `ambientcg_search_assets {q: "wood", type: "material", limit: 8}` | `total_results: 298`, `returned: 8`. First hits: `Wood099`, `Wood098` (knots/rough), `Wood097` (smooth), `Wood096` (softwood, natural), `Wood095`, `WoodFloor051` (parquet plank), `Wood094`, `Wood092`. Each carries `source_page` and `license: "CC0 (verify the asset page)"`. `next_page` offset pagination works. |
| 3 | `kenney_search_packs {query: "village props", category: "3D"}` | `status: "catalogue_discovery_only"`, `results: []`. Returns the official catalogue URL, the robots URL and a four-step manual handoff. **No scraping, no invented links** — this is the designed behaviour, confirmed live. |
| 4 | `quaternius_list_recommended_packs` | `status: "catalogue_discovery_only"`, explicitly `no_api_note`. Four curated packs returned: `cubeworldkit` (108 models, CC0 *as seen*), `stylizednaturemegakit` (116 nature models), `ultimateanimatedanimals` (12 animals, 12+ clips each), `medievalvillage` (44 buildings/props). Every entry carries `licence_status: "MUST BE CHECKED BY THE OWNER"` and `tier_note: "Single free download."` No network request made by the server. |
| 5 | `sonniss_list_gdc2026_parts` | Five official part URLs (`...GameAudioBundle1of5.zip` … `5of5.zip` on `downloads.sonniss.com`), claimed bundle size 7.47 GB+, 347+ files. `no_download_note` confirms the connector never fetches. Mirrors deliberately **not** invented — page handoff only. |
| 6 | `sonniss_get_license_summary` | EULA v2.0, effective **2026-08-27**, English law/English courts. Nine grants (royalty-free, unlimited projects for life, commercial use, modification, no attribution, synchronisation in games/film/TV/podcasts/apps, share with team, seed official torrents) and six restrictions. `ai_training_prohibited: true`, `standalone_redistribution_prohibited: true`. |
| 7 | `skill_view {name: "himesh-asset-library-skills:asset-library-workflow"}` | Loaded in full (14 sections). Confirms the skill is installed and readable in this run. |

No download, extraction, import, record or manifest write tool was called. Every call above is a search, a listing, a metadata read, a handoff description or a licence summary.

### Supplementary read-only configuration checks

- Parsed all five source `plugin.json` files under `tooling/androidharness-plugins/`: each declares a provider-specific root env var (`POLYHAVEN_PROJECT_ROOT`, `AMBIENTCG_PROJECT_ROOT`, `KENNEY_PROJECT_ROOT`, `QUATERNIUS_PROJECT_ROOT`, `SONNISS_PROJECT_ROOT`). Each value is **56 characters and ends with `HimeshLara_Offline3D_Godot`** — matching the declared project path exactly, not the literal string `[redacted]`.
- Grepped the five `server.js` files: all use `PROJECT_MARKER = 'project.godot'` and read their own `ROOT_ENV`. `project.godot` is present at the workspace root.
- `mcp-servers.json` at `/data/user/0/com.androidharness.app/files/mcp-servers.json` holds **only** the two HTTP servers (`supabase`, `cloudflare-api`). Plugin-provided MCP servers are declared by the installed plugin manifests, not by that file — so its absence there is expected, not a misconfiguration.

---

## D. Which tools and skills I would use during production

Provider choice by need, not by availability:

| Production need | Chosen provider | Why |
|---|---|---|
| Terrain, gravel paths, soil, stone walls, roof tile — surfaces that must tile at real scale | **ambientCG** | Full PBR stacks with correct channel separation; 298 wood-family results already indexed; CC0. |
| Sky/environment lighting; one specific believable surface; a reference model | **Poly Haven** | HDRI set plus MD5-verified single-file pulls. Note the mandatory visible credit. |
| Stylised low-poly nature, village architecture, crops, animals | **Quaternius** | Curated to the exact art vocabulary the world needs; four packs already shortlisted; free single downloads. |
| UI icons, simple props, lightweight UI audio | **Kenney** | Stylised CC0 kits; but requires the owner's browser handoff every time. |
| Ambient beds, impacts, foley | **Sonniss** | Genuinely good and licence-clean for shipping — but 7.47 GB and manual-only. |

**Preferred workflow:** load `himesh-asset-library-skills:asset-library-workflow` first — it encodes the approval gate, the status ladder and the mobile budget, and it will stop an asset from being called "imported" when it only downloaded. Load the matching full provider skill only when the detail matters (map channels, variant selection, archive safety, licence wording). Use the concise connector-bundled skills as quick refreshers when context is tight.

**Where I would avoid or defer:**

- **Kenney and Quaternius automation.** Neither publishes a usable API. Every acquisition costs an owner browser round-trip. I would only ask when a specific pack is clearly the best fit, not speculatively.
- **Sonniss as an early step.** 7.47 GB across five parts, manual download, and the project's own 100 MiB / 250 MiB caps mean the connector can never fetch it. Audio is also the last thing a world needs to feel finished. Defer to an audio pass.
- **Poly Haven for photoreal props.** CC0 yes, but photoreal detail fights a stylised fantasy world unless deliberately converted.
- **Bulk pulling anything.** All five servers are built as targeted pipelines, not mirrors; treating them otherwise is the fastest way to a bloated project and an unprovable licence position.

**Art-direction caveat, stated plainly:** the loaded skills describe a *"stylised voxel/hybrid cozy world — life-sim warmth with sandbox freedom, and the Himesh & Lara story at its centre."* ELARUNE: THE WORLDWEAVE is a single-player fantasy open world with one customisable Wayfarer and no Himesh-and-Lara storyline. The skills' **mechanics** (approval gate, status ladder, size caps, licence records, mobile budget) transfer unchanged; their **art-direction sections are now stale** and must be re-read against the new creative bible rather than followed literally. I will not silently overwrite those skill files — that is the owner's call under §E-5.

---

## E. Missing capabilities, limitations and owner actions

**E-1. Write-side project-root resolution is declared correct but still unproven.**
Every root-touching code path (download) also *creates directories*, which would be a write — forbidden in this test. So the definitive proof has not been produced, and I will not claim it. What is proven: the env vars are present, 56 characters, ending in the project folder name; the `project.godot` marker exists at that exact path; the servers launch and respond. **Recommended owner action:** authorise a single canary download — one 1K JPG from Poly Haven, roughly 1–2 MB — as the first write. It proves path containment, provenance manifest append and `hash_verified` in one cheap step. If it fails, nothing is lost and the root is diagnosed before any real asset work.

**E-2. Duplicate plugin generations are installed.**
`himesh-ambientcg-assets` and `himesh-kenney-assets` each have an enabled **global 1.0.0** copy alongside the **project 1.1.0** copy; `himesh-polyhaven-assets` has 1.1.0 in both scopes. Current behaviour is clean (one live MCP namespace per provider, 11 de-duplicated skill names), but the 1.0.0 builds are the generation that carried the project-root bug. **Owner action:** consider disabling the two global 1.0.0 copies so there is one unambiguous source of truth. I made no changes to plugins.

**E-3. Kenney and Quaternius cannot be searched automatically.**
Live behaviour matches the documentation: both return catalogue URLs and a handoff. Any Kenney or Quaternius asset therefore needs the owner to open the official page, confirm the individual pack's price and licence, and supply the official link (Kenney) or place files and confirm the exact licence string (Quaternius). No library-wide licence exists for Quaternius — each pack must be confirmed on its own.

**E-4. Sonniss is a manual, multi-gigabyte, licence-sensitive path.**
Five official ZIPs, 7.47 GB+, no connector download. EULA v2.0 expressly forbids using the effects to train, develop or enhance AI technologies, forbids supplying them as sound effects to anyone, and forbids selling them "as they come". **My standing policy, stated for the record:** I will never upload Sonniss audio to any AI service, never build embeddings or run recognition on it, and never commit archives or WAVs to a public repository. Filenames and ordinary metadata only. Nothing from Sonniss is in this project yet.

**E-5. Skills stale on game identity.**
Ten of the eleven relevant skills carry "Himesh & Lara" framing and a voxel/cozy art direction. They remain mechanically valid but must not drive ELARUNE's creative direction. **Owner action:** decide whether to patch the art-direction sections to ELARUNE, or keep them as-is and treat the creative bible as the sole authority. I will not edit skills without your instruction.

**E-6. No Godot binary is on this shell's PATH.**
`command -v godot godot4` returned nothing. That does not mean Godot is absent from your workflow — but it does mean I currently cannot run `godot --headless --import`, script validation, scene loading checks or `godot-gdscript-headless-testing`-style gates from this shell. Production Step 1 involves creating scenes and scripts, and being unable to compile-check them would be a real handicap. **Owner action:** tell me where the Godot 4.7.2 editor/binary lives, or approve installing a CLI build, before we rely on headless verification.

**E-7. Model identity, reported as instructed.**
The live environment reports this run as `deepseek/deepseek-v4.1-flash-1017-free` over a custom endpoint — not Claude Fable 5.2. I am reporting the runtime value rather than the label in the brief. This does not change what I can do here, but you should know which model actually produced this report.

**E-8. No image-generation ambiguity.**
Cloudflare FLUX and Supabase MCP servers are also connected (7 and 23 tools respectively). They are unrelated to asset acquisition and were not used. Worth knowing they exist if a 2D decal or UI icon is ever needed — but FLUX output is a raster image, never a substitute for a GLB.

---

## F. Confirmation — nothing was changed

- **Tool calls:** 7 read-only MCP/skill calls plus read-only file and shell inspection. Zero `*_download_asset`, `*_download_pack`, `*_record_*`, `*_record_license`, `*_record_manual_import`, `*_record_downloaded_part`, `*_record_extracted_audio` calls.
- **Scenes / scripts / resources / project settings:** none created, none edited.
- **Assets:** none downloaded, none extracted, none imported.
- **Manifests:** `assets/external/*/manifest.json` untouched.
- **Plugins / MCP configuration / skills:** none installed, enabled, disabled, uninstalled, updated or patched.
- **Permissions:** none requested or approved.
- **Godot:** project not opened, nothing imported.
- **`project.godot` integrity:** SHA-256 still `7d9f27d639bacd4cc0cc657e3739ce0d1507fba95a19010763960fb537950156` — **byte-identical** to the hash recorded in the previous report. This is measured, not asserted.
- **Only file operation performed:** the `reports/` rotation described below.

**Report rotation performed:**
- New latest: `reports/(latest) FABLE_PLUGIN_SKILLS_ORIENTATION_TEST.md`
- Archived previous latest: `reports/2026-12-10_Quaternius_Sonniss_Connectors.txt` (prefix removed only; contents preserved exactly)
- Verified: exactly one file in `reports/` begins with `(latest) `.

**Production Step 1 has not started.** No design, architecture, roadmap or content plan was written. Ready for the creative bible and the Step 1 specification.
