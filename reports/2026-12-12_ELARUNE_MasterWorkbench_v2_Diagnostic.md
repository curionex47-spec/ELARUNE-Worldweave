# ELARUNE MASTER WORKBENCH v2.0.0 — Installation Diagnostic Report

| Field | Value |
| --- | --- |
| Report | 2026-12-12_ELARUNE_MasterWorkbench_v2_Diagnostic |
| Run date | 2026-12-12 03:05 IST |
| Plugin | `elarune-master-workbench` 2.0.0 |
| Plugin id | `f7c8ed05-4e16-4a17-9820-6bb3afd0e21d` |
| Install scope | Project — HimeshLara_Offline3D_Godot |
| Installed at | 2026-12-12 02:05 IST (epoch 1797021940720) |
| Project | `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot` |
| Git branch | `step1/vertical-slice` |
| Host | AndroidHarness, Android 16 / API 36, arm64-v8a |
| Node runtime | v26.4.0 |
| Mode | **Read-only** — no writes, downloads, extractions or installs |

---

## 1. Executive verdict

**CONDITIONAL PASS.** The plugin package itself is sound. Every one of its 12 declared MCP
servers starts cleanly, resolves its dependencies and serves exactly the 62 tools the manifest
promises, with zero naming collisions *inside* the plugin. All 23 specialist skills are present,
parse correctly and load.

The failure is at the **host registration layer**: this session registered only **3 of the 11
enabled servers**, exposing **16 of 62 tools** under the plugin's own namespace. The other 46
tools are still callable, but only through the older duplicate plugins that the master workbench
was designed to replace. One capability — Sketchfab — is genuinely unavailable.

Nothing about the plugin's file contents needs to change. The corrective action is
configuration: retire the duplicate plugins and start a fresh Code run.

**Score by area**

| Area | Result |
| --- | --- |
| Package integrity and manifest | PASS |
| Server code and startup | PASS (12/12) |
| Tool surface accuracy | PASS (62/62 declared and served) |
| Registering with the host session | **FAIL** (3/11 servers, 16/62 tools) |
| Skills | PASS (23/23) |
| Naming hygiene | **FAIL** (12 of 12 server ids collide) |
| Capability coverage | 10 of 11 reachable; Sketchfab FAIL |

---

## 2. Method

All checks were non-destructive. No file in the project was created, modified or deleted; no
asset was downloaded or extracted; no server write-tool was invoked.

1. **Manifest inspection** — read `plugin.json` and `docs/TOOL_CATALOG.json` from the installed
   package at `…/plugins/packages/6de3a948-7137-47b9-ae35-47f51b19aded/`.
2. **Static validation** — `node --check` on all 11 JavaScript entry points; dependency audit on
   every `require()`.
3. **Handshake test** — each of the 12 declared servers was launched with its own declared
   `ELARUNE_*` environment and given a real JSON-RPC `initialize` → `tools/list` exchange. This
   proves the server process, its protocol layer and its tool table independently of the host.
   Only `tools/list` was called, so no handler ran and nothing was written.
4. **Live session probe** — read-only calls were made through the MCP tool prefixes actually
   registered in this session to confirm each capability answers.
5. **Conflict analysis** — server ids and skill folder names were compared across all 24
   installed plugins via `installed.json`.
6. **Post-run integrity check** — a 60-minute mtime scan of the project returned zero changed
   files.

---

## 3. Server inventory (12 declared)

| # | Server id | Enabled | Entry point | Declared tools |
| --- | --- | --- | --- | --- |
| 1 | smithsonian-3d | yes | `servers/3d-source-hub.js` | 3 |
| 2 | sketchfab-3d | **no** | `servers/3d-source-hub.js` | 4 |
| 3 | commons-audio | yes | `servers/audio-source-hub.js` | 5 |
| 4 | asset-pipeline | yes | `servers/asset-processing-pipeline.js` | 8 |
| 5 | content-foundry | yes | `servers/world-content-foundry.js` | 8 |
| 6 | 3dassets-dev | yes | `servers/free-3d-catalog-hub.js` | 3 |
| 7 | multi-source-3d | yes | `servers/free-3d-catalog-hub.js` | 4 |
| 8 | himesh-ambientcg | yes | `providers/ambientcg/server.js` | 6 |
| 9 | himesh-kenney | yes | `providers/kenney/server.js` | 5 |
| 10 | himesh-polyhaven | yes | `providers/polyhaven/server.js` | 5 |
| 11 | himesh-quaternius | yes | `providers/quaternius/server.js` | 5 |
| 12 | himesh-sonniss | yes | `providers/sonniss/server.js` | 6 |
| | **Total** | **11 enabled / 1 disabled** | | **62** |

Two servers deliberately share one script and are separated by a mode environment variable:
`3d-source-hub.js` serves smithsonian-3d (`ELARUNE_3D_MODE`) and sketchfab-3d, and
`free-3d-catalog-hub.js` serves 3dassets-dev and multi-source-3d (`ELARUNE_FREE3D_MODE`).

---

## 4. Connection results

Two different questions must not be conflated: whether a server *can* run, and whether the host
*registered* it this session.

| Server | Startup (direct handshake) | Registered in session | Tools loaded |
| --- | --- | --- | --- |
| smithsonian-3d | OK | ✗ | 0 / 3 |
| sketchfab-3d | OK | ✗ (disabled by design) | 0 / 4 |
| commons-audio | OK | ✗ | 0 / 5 |
| asset-pipeline | OK | ✗ | 0 / 8 |
| content-foundry | OK | ✗ | 0 / 8 |
| 3dassets-dev | OK | ✗ | 0 / 3 |
| multi-source-3d | OK | ✗ | 0 / 4 |
| himesh-ambientcg | OK | ✗ | 0 / 6 |
| himesh-kenney | OK | ✗ | 0 / 5 |
| himesh-polyhaven | OK | ✓ | 5 / 5 |
| himesh-quaternius | OK | ✓ | 5 / 5 |
| himesh-sonniss | OK | ✓ | 6 / 6 |
| **Totals** | **12 / 12 OK** | **3 / 11 enabled** | **16 / 62** |

The three registered servers were confirmed by successful live calls:
`polyhaven_search_assets` (69 matches), `quaternius_list_recommended_packs` (1 pack),
`sonniss_list_gdc2026_parts` (5 part URLs). Two of the absent servers were confirmed absent by
direct probe — `3dassets-dev` and `content-foundry` both returned
"unavailable in this workspace or its connection is no longer ready".

**No server failed to start.** There is no crash, no timeout and no protocol error to attribute
the gap to; the host simply did not load them.

---

## 5. Tool inventory per server

Counts above are confirmed three ways: the manifest, `docs/TOOL_CATALOG.json`, and the live
`tools/list` of each handshaken server. All three agree, per server and in total (62). The
catalogue contains **62 unique tool names and no duplicates**.

Appendix A lists all 62 names grouped by server.

---

## 6. Discoverability of the 62 original tools

| Measure | Count |
| --- | --- |
| Tools declared by the plugin | 62 |
| Tools served when a server is started directly | 62 |
| Tools registered under the plugin's own namespace this session | **16** |
| Tools reachable this session through *some* MCP server | **58** |
| Tools reachable nowhere | 4 (Sketchfab) |

The 46 tools not exposed under the plugin's namespace are nevertheless reachable, because the
capabilities they implement are also served by other installed plugins:

- **31 tools** via `elarune-world-production-suite` 1.1.0 (6 servers: smithsonian-3d,
  commons-audio, asset-pipeline, content-foundry, 3dassets-dev, multi-source-3d)
- **27 tools** via the standalone provider plugins (5 servers: himesh-ambientcg, himesh-kenney,
  himesh-polyhaven, himesh-quaternius, himesh-sonniss)

Overlap means the 46 missing plus the 16 loaded totals 74 available ELARUNE MCP tools, against
62 distinct tools in the manifest. So the total capability is a superset of the design — it is
merely fragmented across duplicate servers, which is precisely the condition the master
workbench intended to remove.

---

## 7. Specialist skills (23 of 23)

All 23 declared skill folders exist under `skills/`, each containing a `SKILL.md` with valid
front matter (name, description, category). No folder is empty and none is missing its entry
file. The host catalogue advertises all 23, and two were loaded end-to-end during the run
(`elarune-biome-generation` and `sonniss-audio-provider`) with full body text returned.

| Group | Skills |
| --- | --- |
| Creative (11) | aquatic-life, architecture-generation, audio-production, biome-generation, boss-encounter-design, content-optimization-licensing, dungeon-generation, flora-and-ecology, npc-creation-offline-ai, procedural-creature-design, rigging-animation |
| Sourcing (1) | elarune-3d-asset-sourcing |
| Provider — library edition (5) | ambientcg-assets-library, kenney-assets-library, polyhaven-assets-library, quaternius-assets-external, sonniss-audio-external |
| Provider — connector edition (5) | ambientcg-assets-provider, kenney-assets-provider, polyhaven-assets-provider, quaternius-assets-provider, sonniss-audio-provider |
| Workflow (1) | asset-library-workflow |

The deliberate duplication of each provider as a *library* and a *connector* edition is by
design, per the plugin manifest, and is not a defect.

---

## 8. Startup health and dependencies

| Item | Result |
| --- | --- |
| `node --check` on all 11 JS files | 11 / 11 pass |
| Runtime | Node v26.4.0 |
| `node_modules` present | No — correctly absent |
| External npm dependencies | None |
| Modules required | `node:fs`, `node:fs/promises`, `node:path`, `node:crypto`, `node:zlib`, `../lib/common` |
| Startup stderr | Only normal banners (`[polyhaven] … ready on stdio`) |
| Startup filesystem writes | None — all `mkdir` calls sit inside download/record handlers, confirmed by reading the source |
| logcat MCP errors | None found |

The bundled provider copies are **byte-identical** (SHA-256) to the standalone
`himesh-*-assets` plugins' `server.js`, so there is no code drift between them. All five report
internal banner `SERVER_VERSION = 1.0.0` while the containing plugin declares 1.1.1 / 1.0.1 —
a cosmetic version-string inconsistency only.

---

## 9. Naming conflicts

Across the 24 installed plugins there are **28 MCP server declarations** but only
**13 distinct server ids**; **12 ids are declared more than once**. All 12 of the master
workbench's ids are among them — a 100% collision rate.

| Server id | Declared by | Enabled |
| --- | --- | --- |
| himesh-ambientcg | himesh-ambientcg-assets 1.0.0 (global) | yes |
| | himesh-ambientcg-assets 1.1.1 (project) | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| himesh-kenney | himesh-kenney-assets 1.0.0 (global) | yes |
| | himesh-kenney-assets 1.1.1 (project) | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| himesh-polyhaven | himesh-polyhaven-assets 1.1.0 (global) | yes |
| | himesh-polyhaven-assets 1.1.1 (project) | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| himesh-quaternius | himesh-quaternius-assets 1.0.1 (project) | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| himesh-sonniss | himesh-sonniss-audio 1.0.1 (project) | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| smithsonian-3d | elarune-world-production-suite 1.1.0 | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| sketchfab-3d | elarune-world-production-suite 1.1.0 | no |
| | **elarune-master-workbench 2.0.0** | no |
| commons-audio | elarune-world-production-suite 1.1.0 | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| asset-pipeline | elarune-world-production-suite 1.1.0 | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| content-foundry | elarune-world-production-suite 1.1.0 | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| 3dassets-dev | elarune-world-production-suite 1.1.0 | yes |
| | **elarune-master-workbench 2.0.0** | yes |
| multi-source-3d | elarune-world-production-suite 1.1.0 | yes |
| | **elarune-master-workbench 2.0.0** | yes |

Skill folder names also collide across plugins (`ambientcg-assets`, `kenney-assets`,
`polyhaven-assets`, `quaternius-assets`, `sonniss-audio`, `asset-library-workflow` each appear in
two plugins). This is harmless because skills are namespaced by plugin id in the catalogue, and
all 23 master-workbench skills remain individually addressable.

---

## 10. Capability matrix

| Capability | Status | Serving plugin | Evidence |
| --- | --- | --- | --- |
| Poly Haven | **PASS** | master workbench | search returned 69 matches for "gravel" |
| Quaternius | **PASS** | master workbench | 1 recommended pack, manual-handoff only by design |
| Sonniss audio | **PASS** | master workbench | 5 official part URLs, EULA v2.0 |
| 3DAssets.dev | **PASS** | legacy suite | 31 results for "stone well", CC0 confirmed |
| 3D Asset Server (multi-source) | **PASS** | legacy suite | 28 source providers listed |
| Smithsonian 3D | **PASS** | legacy suite | 63 rows for "shell" |
| Wikimedia Commons audio | **PASS** | legacy suite | 1137 hits for "rain" |
| asset-pipeline | **PASS** | legacy suite | `scan_asset_tree` returned 5 files with SHA-256 |
| ambientCG | **PASS** | standalone plugin | 334 results for "wood" |
| Kenney | **PASS** | standalone plugin | discovery-only by design (no scraping) |
| **Sketchfab** | **FAIL** | none | server disabled; no OAuth token configured |

The Commons licence gate behaved correctly under test: a CC BY-SA file was returned with
`license_gate: "blocked-share-alike-review"` and `commercial_pipeline_allowed: false`, proving
the share-alike block works rather than merely being documented.

---

## 11. Unavailable capabilities — stated plainly

1. **Sketchfab search and download.** No server is registered. The server is disabled in the
   manifest because `SKETCHFAB_ACCESS_TOKEN` is unset. Whether a token exists elsewhere in the
   secret store could not be verified, because a disabled server is never launched. Its 4 tools
   (`search_sketchfab_models`, `get_sketchfab_model_details`, `get_sketchfab_auth_status`,
   `download_sketchfab_model_archive`) do not exist in this session.
2. **Content Foundry generation output.** The 8 tools work, but the Godot scaffold is not
   installed — `scripts/foundry`, `data/foundry` and `data/foundry/blueprints` are all absent,
   and `get_foundry_status` reports `generator_script: "not installed"`. Blueprint creation and
   procedural `.tscn` generation cannot produce usable output until the owner approves
   `install_foundry_scaffold`.
3. **Programmatic catalogue search for Kenney and Quaternius.** Impossible by design, not broken.
   Kenney's `robots.txt` disallows automated access to `/assets/`, and Quaternius publishes no
   API. Both connectors are manual handoffs. Do not read a `results: []` response as a failure.
4. **Sonniss downloading.** Deliberately absent. The 7.47 GB bundle exceeds the connector's
   100 MiB file / 250 MiB process caps; it must be fetched in a browser.
5. **Audio auditioning, waveform analysis or fingerprinting.** Neither audio server can play,
   inspect or analyse audio. They acquire and record provenance only.
6. **Tool registration under the plugin's own namespace.** 46 of 62 tools do not answer to an
   `mcp__elarune_ma_6497_*` name in this session.

---

## 12. Root-cause analysis

Three candidate explanations were tested.

| Hypothesis | Result | Reasoning |
| --- | --- | --- |
| Server code or dependency failure | **Rejected** | 12/12 servers handshake and list every tool; `node --check` passes; no missing modules |
| Broken manifest encoding | **Rejected** | `plugin.json` parses; every script path resolves; every declared count matches `tools/list` |
| Host-side registration or id collision | **Supported** | 12 of 12 ids are duplicated; loaded set is a subset (3 servers); a second, unrelated plugin also failed to register |

**Assessment.** The loaded subset is exactly the three servers whose declarations differ from
other plugins only in environment value, while every server whose id is shared with
`elarune-world-production-suite` or the standalone provider plugins went unloaded. The most
probable mechanism is that the host resolved each duplicated id to the declaration it had
already loaded, and the master workbench's copy lost that race.

**Corroborating evidence outside ELARUNE.** `cloudflare-flux-imagegen 1.0.2` declares an enabled
server (`cloudflare-flux`, which carries a secret reference) and its `generate_image` /
`generate_texture` tools are likewise absent. A defect in one ELARUNE package cannot explain
that; a session-wide registration limit or collision rule can.

What cannot be determined from inside this session is the host's exact tie-breaking rule. That
gap is recorded here rather than guessed at.

---

## 13. Remediation plan

Ordered, reversible, and none of it requires editing plugin content.

1. **Disable the superseded project-scope plugins** so each server id has exactly one owner:
   - `elarune-world-production-suite` 1.1.0
   - `himesh-ambientcg-assets` 1.1.1
   - `himesh-kenney-assets` 1.1.1
   - `himesh-polyhaven-assets` 1.1.1
   - `himesh-quaternius-assets` 1.0.1
   - `himesh-sonniss-audio` 1.0.1
   - `himesh-asset-library-skills` 1.0.1 and `himesh-external-asset-skills` 1.0.1 (skills-only
     duplicates; optional, they register no servers)
2. **Also consider the global duplicates** `himesh-ambientcg-assets` 1.0.0,
   `himesh-kenney-assets` 1.0.0 and `himesh-polyhaven-assets` 1.1.0, which collide with ids the
   master workbench now provides. Disabling them removes the last ambiguity.
3. **Do not delete anything.** Disabling is reversible; the source ZIPs remain the rollback path.
4. **Start a fresh Code run.** The plugin's own instructions require this: an existing run
   retains the tool configuration it captured at start.
5. **Re-run this diagnostic.** Expected result after the change: 11 of 11 enabled servers
   registered, 58 of 62 tools under the plugin's namespace, 16 MCP servers reduced to 11.
   Sketchfab remains at 0 by design until a token is configured.
6. **Optional, for Content Foundry** — approve `install_foundry_scaffold` once, so procedural
   scene generation has its Godot-side target.

If step 5 still shows missing servers, the residual cause is host-side and should be raised as
an AndroidHarness MCP-registration issue rather than a plugin issue.

---

## 14. Requested checks — summary

| # | Check | Result |
| --- | --- | --- |
| 1 | List all MCP servers provided by the plugin | **PASS** — 12 enumerated |
| 2 | Report which connected and which failed | **FAIL** — 3 of 11 enabled registered; none failed at process level |
| 3 | Number of tools registered by each server | **PASS** — all 12 match the manifest; 62 total, 0 duplicates |
| 4 | Verify all 62 original tools are discoverable | **FAIL** — 16/62 under the plugin's namespace; 58/62 reachable overall; 4 Sketchfab by design |
| 5 | Verify the 23 specialist skills are accessible | **PASS** — 23/23 folders valid; 2 loaded live |
| 6 | Startup errors, missing dependencies, naming conflicts, unavailable tools | **FAIL** — no startup errors and no missing dependencies, but 12/12 ids collide and 46 tools are unloaded |
| 7 | Confirm named capabilities are accessible | **FAIL** — 10 of 11 reachable, Sketchfab not; most only via legacy servers |
| 8 | Report unavailable capability honestly | **PASS** — section 11 |

---

## 15. Read-only statement

- Project files created, modified or deleted: **none**. A 60-minute mtime scan after the run
  returned zero changed files outside `.git/` and `.godot/`.
- Assets downloaded or extracted: **none**. No tool call carried a confirmation argument.
- Server write handlers invoked: **none**. Only `tools/list` and read-only search/status calls.
- The diagnostic harness scripts were executed from stdin; no scratch or project file was
  created to run them.
- This report is the only file written.

Note: `git status` on the project shows pre-existing working-tree modifications and untracked
`*.uid` files. Those predate this run and were not touched.

This report was written after the diagnostic, on explicit request. The diagnostic run itself
made no project writes, including no report file.

---

## Appendix A — all 62 tool names

| Server | Tools |
| --- | --- |
| smithsonian-3d (3) | `search_smithsonian_3d`, `get_smithsonian_3d_files`, `download_smithsonian_glb` |
| sketchfab-3d (4) | `search_sketchfab_models`, `get_sketchfab_model_details`, `get_sketchfab_auth_status`, `download_sketchfab_model_archive` |
| commons-audio (5) | `search_commons_audio`, `get_commons_audio_file_details`, `download_commons_audio`, `format_commons_audio_attribution`, `list_local_audio_assets` |
| asset-pipeline (8) | `inspect_glb`, `inspect_gltf_scene`, `safe_extract_model_archive`, `scan_asset_tree`, `record_asset_import_state`, `generate_asset_attribution_report`, `find_duplicate_assets`, `validate_asset_provenance` |
| content-foundry (8) | `get_foundry_status`, `install_foundry_scaffold`, `validate_content_blueprint`, `create_content_blueprint`, `create_content_batch`, `generate_procedural_scene`, `list_content_blueprints`, `create_content_batch_plan` |
| 3dassets-dev (3) | `search_3dassets_dev_models`, `get_3dassets_dev_model_details`, `download_3dassets_dev_glb` |
| multi-source-3d (4) | `search_multi_source_3d_assets`, `get_multi_source_3d_asset_details`, `list_multi_source_3d_providers`, `download_multi_source_3d_glb` |
| himesh-ambientcg (6) | `ambientcg_search_assets`, `ambientcg_get_asset`, `ambientcg_get_download_options`, `ambientcg_download_asset`, `ambientcg_list_categories`, `ambientcg_list_collections` |
| himesh-kenney (5) | `kenney_search_packs`, `kenney_get_pack_details`, `kenney_get_download_link`, `kenney_download_pack`, `kenney_record_license` |
| himesh-polyhaven (5) | `polyhaven_search_assets`, `polyhaven_get_asset`, `polyhaven_get_download_options`, `polyhaven_download_asset`, `polyhaven_list_categories` |
| himesh-quaternius (5) | `quaternius_list_recommended_packs`, `quaternius_get_pack_details`, `quaternius_get_download_handoff`, `quaternius_record_pack`, `quaternius_record_manual_import` |
| himesh-sonniss (6) | `sonniss_list_gdc2026_parts`, `sonniss_get_license_summary`, `sonniss_get_tracklist_reference`, `sonniss_record_downloaded_part`, `sonniss_record_extracted_audio`, `sonniss_list_local_assets` |

## Appendix B — installed plugin inventory (24)

Global scope (15): agentic-bundle-indie-game-dev 22.1.0, cloudflare-flux-imagegen 1.0.2,
disciplines, gamedev, genres, godot, himesh-ambientcg-assets 1.0.0,
himesh-asset-library-skills 1.0.0, himesh-kenney-assets 1.0.0, himesh-polyhaven-assets 1.1.0,
router, skills, threejs-game-skills, threejs-scenes-skill, ui-ux-pro-max 2.15.0.

Project scope (9): elarune-master-workbench 2.0.0, elarune-world-production-suite 1.1.0,
himesh-ambientcg-assets 1.1.1, himesh-asset-library-skills 1.0.1,
himesh-external-asset-skills 1.0.1, himesh-kenney-assets 1.1.1, himesh-polyhaven-assets 1.1.1,
himesh-quaternius-assets 1.0.1, himesh-sonniss-audio 1.0.1.

User-configured MCP servers (outside plugins): `supabase` (23 tools), `cloudflare-api`
(8 tools). Session MCP total: 16 servers, 105 tools.

## Appendix C — artefacts inspected

- `…/plugins/packages/6de3a948-7137-47b9-ae35-47f51b19aded/plugin.json`
- `…/docs/TOOL_CATALOG.json`, `…/docs/SKILL_INVENTORY.json`, `…/docs/TOOL_CATALOG.md`
- `…/servers/*.js` (5), `…/providers/*/server.js` (5), `…/lib/common.js`
- `…/skills/*/SKILL.md` (23)
- `…/plugins/installed.json`
- Project `assets/external/` tree, `reports/`, `project.godot` presence (read-only)
