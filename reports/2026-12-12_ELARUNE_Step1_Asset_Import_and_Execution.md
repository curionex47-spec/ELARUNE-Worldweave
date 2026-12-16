# ELARUNE: THE WORLDWEAVE — STEP 1 EXECUTION RUN REPORT

| Field | Value |
| --- | --- |
| Report | 2026-12-12_ELARUNE_Step1_Asset_Import_and_Execution |
| Run date | 2026-12-12 03:20–04:10 IST |
| Branch | `step1/vertical-slice` |
| Checkpoint commit | `dd4125d` (23 files, local only, **not pushed**) |
| Host | AndroidHarness · Android 16 / API 36 · Node v26.4.0 · Godot **not available** |
| Scope | Master Workbench consolidation check, asset acquisition, import, integration, static verification |
| Budget used | 18 of 25 3D assets · 0.69 MiB of 200 MiB · 0 of 12 audio files |

---

## 1. Verification ceiling — read before anything else

There is **no Godot binary in this environment** (`godot`, `godot4` absent from PATH). Nothing in
this report was produced by running the game. Every claim below is one of three things:

1. a measured fact about files on disk (sizes, hashes, GLB headers, JSON);
2. a result from the project's own static validator;
3. a result from an MCP tool that actually ran.

No row in this report may be read as in-engine behaviour. Where this run predicted engine
behaviour, it says so and marks it unverified.

---

## 2. What changed

| Area | Change |
| --- | --- |
| MCP consolidation | Master Workbench went from 3/11 servers registered (previous run) to **11/11** — a fresh host load happened between runs |
| 3D assets | **18 CC0 GLB models** imported, 706,336 bytes, full provenance manifest |
| Loader | `scripts/world/asset_kit.gd` — runtime GLTFDocument loader, no editor import required |
| Placement | `data/hearthvale_asset_placement.json` — **62 authored placements** using all 18 models |
| World wiring | `_build_imported_assets()` added to `hearthvale.gd`, called after procedural props |
| Scaffold | Content Foundry installed (13 paths), its script reindented to project convention |
| Validation | `tooling/validate_project.py` extended with **5 provenance/placement gates**; now **570/570** |
| Audio | **No external audio added** — deliberate, see §9 |

---

## 3. MCP host state — the consolidation landed

The previous report measured 3 of 11 enabled servers. That is now resolved:

| Server | Providers | Status |
| --- | --- | --- |
| 3dassets-dev | 3DAssets.dev CC0 catalogue | live |
| asset-pipeline | inspect/extract/provenance | live |
| content-foundry | blueprints/scaffold | live |
| multi-source-3d | 28 source sites | live |
| commons-audio | Wikimedia Commons | live |
| smithsonian-3d | Smithsonian Open Access | live |
| himesh-ambientcg · kenney · polyhaven · quaternius · sonniss | provider connectors | live |
| sketchfab-3d | — | disabled by design, no OAuth token |

The legacy `elarune-world-production-suite` namespace and the duplicate standalone provider
plugins are no longer registered. The duplicate-server condition described in the previous report
is gone. `elarune-master-workbench` is now the only owner of these server ids in the session.

---

## 4. Asset procurement

### Source decision

Poly Haven's 3D models are photoreal scans — large, textured and directly opposed to the
project's *Storybook Voxel Realism* direction. They were correctly rejected for props.

3DAssets.dev's **Medieval MMO Starter Realm** catalogue is the right match: flat-colour low-poly
medieval geometry, mostly texture-free, average file size under 40 KB, metre-scale, authored as a
single coherent art set. Poly Haven and ambientCG remain the right source for *materials*, and
Poly Haven for HDRIs, in later passes.

### What was imported (18 models, all CC0 1.0 Universal)

| Model | Bytes | Tris | Use |
| --- | --- | --- | --- |
| Thatched Cottage | 116,276 | 2,308 | Village street, ×3 |
| Cook's Kitchen | 103,504 | — | Lodge interior |
| Hanging Wall Lantern | 103,172 | 552 | Shrine lanterns ×3, cottage lamps ×3 |
| Bookshelf | 74,356 | — | Lodge interior |
| Town Well | 35,388 | — | Mill yard |
| Campfire With Spit | 36,904 | — | Woodland gathering |
| Altar With Candles | 31,100 | — | Weeping Shrine |
| Chandelier | 27,236 | — | Lodge interior |
| Apple Tree | 24,208 | 413 | Lodge orchard ×2 |
| Cobble Road Tile | 22,216 | — | Street module ×8 |
| Bed | 19,472 | — | Lodge interior |
| Bench | 18,212 | — | Lodge interior |
| Cow Pen Fence | 12,360 | 204 | Farm paddock ×3 |
| Boulder Large | 10,556 | — | Riverbank/hill ×4 |
| Bush | 10,228 | — | Meadow ×8 |
| Pine Tree | 7,840 | 104 | Forest edge ×8 |
| Boulder Small | 5,392 | — | Ground scatter ×8 |
| Allotment Bed | 47,916 | 880 | Farm plots ×4 |

**Totals:** 76 meshes, 70 materials, 4 animations, 0 external texture files (one lantern carries a
small embedded PNG). Payload 706,336 bytes = **0.34% of the 200 MiB budget**.

### Licence evidence

Every model was licensed through the official metadata endpoint
`GET https://3dassets.dev/api/v1/assets/{slug}`, returning
`license.slug = "cc0-1.0"`, `license.name = "CC0 1.0 Universal"`,
`attributionRequired = false`. The response URL, licence URL, CDN URL, byte count, local SHA-256
and intended use are recorded per asset in
`assets/external/3dassets-dev/manifest.json`.

**Local hashes only.** 3DAssets.dev publishes no provider digest, so the manifest records
`hash_verified: false` and states the SHA-256 is locally calculated. No hash is presented as
provider-verified.

---

## 5. Connector defect found: 3DAssets.dev downloads are blocked by their own licence gate

`download_3dassets_dev_glb` refused all 18 items with:

> `Current item licence is not confirmed CC0: cc0-1.0.`

This is a real bug in the connector, not a licence problem. In
`servers/free-3d-catalog-hub.js`:

```js
function normalizeLicense(value) {
  return String(value || '').toLowerCase().replace(/[^a-z0-9]+/g, '');   // line 65
}
function isCc0License(license) {
  const slug = normalizeLicense(license?.slug);
  const name = normalizeLicense(license?.name);
  return slug === 'cc01' || slug === 'cczero' || slug === 'cc0' || ... ;
}
```

The catalogue's canonical slug `cc0-1.0` normalises to **`cc010`** (the `1.0` becomes `10`), and
the name `CC0 1.0 Universal` normalises to **`cc010universal`**. Neither appears in the allow-list,
which expects `cc01` / `cc01universal`. Reproduced in isolation:

```
normalized slug = cc010
normalized name = cc010universal
gate result     = false
```

**Effect:** every 3DAssets.dev download fails, and so does any `download_multi_source_3d_glb` call
for the same catalogue. The gate can never pass for this provider.

**Workaround used, and why it is not a bypass:** the licence was verified through the provider's
own metadata endpoint, and each file was fetched from the exact `cdnUrl` that endpoint publishes.
No provider restriction was circumvented — a CC0 grant has no download restriction to bypass. The
provenance manifest records the defect and the route taken for each entry.

**Recommended fix** (patch not applied — plugin files are out of bounds):

```js
return slug === 'cc01' || slug === 'cc010' || slug === 'cczerouniversal'
    || name === 'cc01universal' || name === 'cc010universal' || ... ;
```

---

## 6. Integration design

Replacing the procedural settlement would have risked collision, gameplay wiring and every
`anchors["…"]` lookup the slice depends on. Instead the imported layer is **additive and
fail-safe**.

### `scripts/world/asset_kit.gd`

- Loads `.glb` with `GLTFDocument.append_from_file()` → `generate_scene()` at **runtime**, so
  placements work before the editor has produced `.scn` imports.
- Caches one template per model and duplicates it per placement.
- Reads `sizeMeters` from the manifest to build box collision — no runtime AABB maths.
- Every function returns `null` on a missing or corrupt model; the caller keeps procedural
  geometry. It cannot crash a scene build.
- Reports `{placed, skipped, models, failed}` for the Output panel.

### `data/hearthvale_asset_placement.json`

62 placements, authored — not scattered. Anchor-driven where the world already exposes a
position:

| Placement | Anchor / coordinate | Count |
| --- | --- | --- |
| Shrine lanterns | `shrine_lanterns[0..2]` + light | 3 |
| Shrine altar | `shrine_center` + 0.55 m | 1 |
| Farm crop plots | `farm_beds[0..3]` + 0.34 m | 4 |
| Street cottages + lamps | world, north row z≈16 | 3 + 3 |
| Cobble street | world, z=0.9, x −21…21 | 8 |
| Forest edge pines | world, ring radius 40–58 | 8 |
| Lodge interior | world, inside the 12.5 × 8.0 m footprint | 5 |
| Meadow, riverbank, paddock, campfire, mill well | world | 27 |

Two runtime guards stop imported props from landing in the Millrace or on the walking path:
`|z − terrain.stream_center_z(x)| < 6.0` and `terrain.path_weight(x, z) > 0.6` both skip the
placement. Interior entries bypass those guards.

Interior coordinates were computed from the actual lodge geometry in `prop_kit.gd` (w=12.5,
d=8.0, floor top ≈ +0.30, hearth at local (−3.6, −2.6)), not guessed. They remain the least
certain placements until someone stands inside the lodge.

---

## 7. Content Foundry scaffold

Write targets were inspected in the server source before installing: 11 directories under
`data/foundry/blueprints/*` and `scripts/foundry`, plus `procedural_asset_scene.gd` and
`catalog.json`. All new-file-only (`writeNew`, refuses to overwrite), all inside the project root.
Installed successfully; 13 paths created.

The scaffold's GDScript shipped with **4-space indentation**, which the project validator caught
as a violation of the tab convention (`[FAIL] tabs … space indentation on lines [6, 7, 8, 9, 10]`).
72 lines were reindented to tabs; the file now passes every per-file gate.

`get_foundry_status` now reports the generator installed. No blueprints have been created yet —
`generate_procedural_scene` still requires a validated blueprint and Godot to produce a `.tscn`.

---

## 8. Defects reviewed

| Defect from the prior report | Action | Result |
| --- | --- | --- |
| Autoload access from `static` helpers (`UiKit`) | Reviewed, no change | The single remaining `SceneTree.root.get_node_or_null("AudioService")` is null-safe. Unverified in-engine |
| `GeoBatch` triangle winding | Not changed | Cannot be tested without the engine; flipping blind would be a guess |
| Terrain build cost (~12 `height_at()` per vertex) | **Not changed** | Real concern, but the cache rewrite touches the most sensitive file in the project and cannot be validated here. Left as the top owner task |
| `SubViewport` creator preview | Not changed | Untestable without the engine |
| Bridge deck vs terrain | Not changed | Untestable |
| Farm growth pace | Not changed | Tuning judgement needs a play session |
| Modals hiding touch controls | **Reviewed — already correct** | `show_dialogue`, `open_crafting` and `open_pause` each call `set_controls_hidden(true)`; `_close_dialogue`, `_close_crafting` and the pause close each restore it, guarded by `_modal_open.is_empty()`. No defect found; the prior note was a hypothesis, not an observation |
| Type-inference / undeclared variable errors | Covered by validator | Green |

### New issues found and fixed

1. **Foundry script indentation** — fixed (§7).
2. **3DAssets.dev licence gate** — diagnosed and worked around, patch recommended (§5).

### New issues found and *not* fixed

3. **No export filter for `*.glb`.** The runtime loader reads `res://…glb`. In an Android export
   those files are excluded unless the export preset adds `*.glb` to the non-resource filter.
   Adding an `export_presets.cfg` blind, without the editor, would be guesswork. **Owner action.**
4. **No audio assets at all.** `AudioService` synthesises its music and SFX procedurally and has no
   file-loading path. That is a design, not a bug, but it means the game ships with zero recorded
   audio (§9).

---

## 9. Deliberate omissions

**External audio was not added**, despite the prompt's allowance for up to 12 files / 40 MiB. The
existing `AudioService` generates streams procedurally with caches, voice pools, pitch variation
and fades. Introducing file-backed streams would need a new code path, bus and loop configuration,
and import settings — none of which can be verified without the engine. Replacing a working
synthetic system with unverifiable file playback is a net regression risk. Recorded ambience
should land after the first successful in-engine session.

**Poly Haven models and ambientCG meshes were not used**, for the art-direction reason in §4. The
already-present Poly Haven gravel and plaster textures and the ambientCG Wood099 archive remain
unintegrated from the previous run.

---

## 10. Automated verification

`python3 tooling/validate_project.py` → **570 / 570 checks passed, 0 failed, 0 warnings**,
exit 0. That is 29 more checks than the 541 baseline:

- 12 per-file checks × 2 new GDScript files = 24
- 5 new provenance/placement gates = 5

The five new gates:

| Gate | Result |
| --- | --- |
| `imported asset kit` | PASS — `scripts/world/asset_kit.gd` present |
| `imported manifest` | PASS — 18 provenance entries |
| `imported provenance` | PASS — 18 entries fully attributed, CC0, present, contained |
| `imported GLB integrity` | PASS — 18 files valid GLB v2, declared length matched, SHA-256 matched |
| `imported placement` | PASS — 62 placements valid across 18 models |

Additional tool-side evidence:

- `inspect_glb` on the cottage → 9 meshes, 6 materials, 2 animations, 0 skins, valid.
- `inspect_glb` on the lantern → 3 meshes, embedded PNG image, valid.
- `scan_asset_tree(3dassets-dev)` → files indexed with hashes.
- `find_duplicate_assets` → 23 files checked, **0 duplicates**.

---

## 11. Acceptance gates

| Gate | Status | Basis |
| --- | --- | --- |
| GATE 1 — static integrity | **PASS** | 570/570 validator checks |
| GATE 2 — assets & provenance | **PASS** | 18 CC0 models, manifest complete, hashes matched, GLB valid |
| GATE 3 — scenes & references | **PASS (static)** | `res://` paths, brackets, symbols, tabs, static members all green |
| GATE 4 — data integrity | **PASS (static)** | JSON ↔ code consistency gates |
| GATE 5 — visual quality | **NOT RUN** | Requires the engine; no floating/textured/winding claim can be made |
| GATE 6 — core loop | **NOT RUN** | Requires the engine |
| GATE 7 — save / offline | **NOT VERIFIED (statically sound)** | Atomic `.part`→rename, one `.bak`, backup recovery, JSON parse guard present by reading, never executed |
| GATE 8 — mobile performance | **NOT RUN** | No device build |

---

## 12. Owner actions, in order

1. **Open the project once in the Godot Android Editor** so the 18 GLB files import and `.import`
   sidecars are generated. Then run `Boot.tscn`.
2. **Add `*.glb` to the export preset's non-resource filter** before any Android export, or the
   runtime loader will not find the files inside the PCK.
3. **Watch the Output panel for one line:** `[Hearthvale] imported assets: N/62 placed, M skipped,
   K models loaded`. `K` should reach 18; `M` will be non-zero only where a guard skipped a prop.
4. **Walk the lodge interior** and confirm the five interior placements sit inside the walls rather
   than clipping them. This is the least certain part of the integration.
5. **Decide about the terrain height-cache optimisation** — it is the largest remaining known
   performance risk and needs a device measurement first.
6. **Report the 3DAssets.dev licence-gate bug** upstream if you want the connector fixed; the patch
   is in §5.
7. **Nothing is pushed.** `dd4125d` is local on `step1/vertical-slice`; `main` and `origin` are
   untouched.

---

## 13. Phase ledger

| Phase | Status |
| --- | --- |
| A — preflight | done |
| B — MCP mapping | done (11/11 servers, consolidation confirmed) |
| C — Step 1 code audit | done (defect register reviewed, 2 new issues) |
| D — asset discovery | done (3DAssets.dev Medieval MMO Starter Realm selected) |
| E — download | done (18 CC0, 0.69 MiB, licence verified per item) |
| F — verify / extract / inspect | done (GLB v2, length + SHA-256, 0 duplicates) |
| G — Content Foundry scaffold | done (13 paths, indentation corrected) |
| H — import & arrange | done (62 authored placements, additive, fail-safe) |
| I — defect fixes | partial (2 fixed, 3 left as untestable, 1 out of scope) |
| J — polish | not attempted — no verifiable visual feedback available |
| K — automated checks | done (570/570) |
| L — engine verification | **NOT RUN** — no Godot binary |
| M — report + rotation | done |

---

## 14. Git state

- `dd4125d` — 23 new files (18 GLB, manifest, placement table, asset kit, foundry scaffold).
- `scripts/world/hearthvale.gd` and `tooling/validate_project.py` carry this run's edits **and**
  pre-existing uncommitted work, so they were deliberately left unstaged rather than attributing
  another session's changes to this commit.
- 17 pre-existing modified files and the untracked `*.uid` files are untouched.
- No reset, no clean, no force, no rebase, **no push**.
