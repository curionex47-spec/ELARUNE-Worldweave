# ELARUNE Clean-Slate Rebuild — Asset & Licence Register

Date: 2026-12-17. Scope: actual files inspected under
`~/workspace/elarune/package/ELARUNE_MUSE_FULL_GAME_PRODUCTION_WITH_BMW_PACK_V2/`
(49 files, ~112 MB) plus uploads. Paths below are relative to that package root.
Authority: Superseding Clean-Slate Directive §1/§2/§8 (owner assets only after
verifying file, quality, compatibility, provenance, licence; third-party only
where licence permits, attribution recorded). Old-prototype assets are excluded
entirely by directive §2 and are not registered here.

## Gaps recorded honestly

- **Visual Detailing Parts 01/02/03 (Weather/Wind/Sky; Water/Terrain/Living
  World; Lighting/VFX/Mobile) were NOT found** in `~/workspace/user/files/`
  (only the 3 production ZIPs, `deep-research-report.md` = Visual Detailing
  Master Prompt, the clean-slate directive, and one photo). Planning proceeds
  from the Master Prompt + directive §7; parts must be re-uploaded for
  traceability.
- Manifest lists 25 files; 23 present with matching size/SHA-256. Missing:
  `04_OWNER_ASSET_DROP/05_LICENSES_PROVENANCE_AND_SOURCE_NOTES/asset_provenance_template.csv`
  and `04_OWNER_ASSET_DROP/99_EXCLUDED_OTHER_CARS_DO_NOT_UPLOAD/README_ONLY.txt`
  (template/readme only, no game content).
- No licence/provenance file accompanies the nature assets. Status: UNRESOLVED.

## Decision key

USE = may enter rebuild as-is · REFERENCE = inspiration only, never shipped ·
HOLD = do not use until licence/provenance resolved · SANDBOX-ONLY = BMW rules ·
EXCLUDE = not part of the game.

## 1. BMW sandbox assets (directive §8: separate, licence-gated, M9)

| Path | Type / size | Licence & provenance | Decision |
|---|---|---|---|
| `04_OWNER_ASSET_DROP/01_BMW_ONLY_GLB/BMW_M8_Competition_Widebody.glb` | GLB, 42,831,916 B, SHA-256 `558d7c06…367839b` verified; 1,247,959 tris, 58 nodes, 56 meshes, 26 materials/images, no anim/skin | Embedded metadata: "BMW M8 Competition Widebody" by blakebella (Sketchfab), **CC-BY-NC-ND-4.0** | SANDBOX-ONLY. Attribution required; non-commercial; **no derivatives** (no decimation/retopo/texture edit/re-export). Runtime-only scene transforms. Exclude from campaign and any commercial/store build. 1.25M tris needs minimal sandbox scene or permission/replacement. BMW badges = trademark risk; original mode label if distributed |
| `00_MUSE_SPLIT_AND_REASSEMBLY/BMW_M8_Competition_Widebody.glb.part001-of-002` / `part002-of-002` | Binary chunks, 21,415,958 B each, hashes verified | Same as GLB (transport split) | EXCLUDE from game; archive only |
| `04_OWNER_ASSET_DROP/03_BMW_TEXTURES_AND_SIDECARS/bmw/m8.bin` | 24,423,684 B gzip duplicate of the GLB (verified in memory, identical hash) | Same CC-BY-NC-ND-4.0 | SANDBOX-ONLY duplicate; keep intact, never append/rename; do not ship both copies |
| `04_OWNER_ASSET_DROP/03_BMW_TEXTURES_AND_SIDECARS/bmw.js` / `brakes.js` / `exhaust.js` | Three.js support code (23,237 / 9,948 / 10,396 B) | Unknown licence; references `m8.bin` | REFERENCE only (behaviour ideas); not Godot code, do not port verbatim |
| `00_MUSE_SPLIT_AND_REASSEMBLY/*` (guide, CSV, `reassemble_bmw_glb.py`, upload map) | Reconstruction docs/helper | Owner-supplied | EXCLUDE from game; production archive |

## 2. Nature flora / trees / textures — licence UNRESOLVED → HOLD

No author, source, or licence recorded anywhere in the package. Under directive
§2 these may not enter the rebuild until provenance is confirmed by the owner.
They may be inspected locally for scale/silhouette reference only.

| Path | Type / size | Notes | Decision |
|---|---|---|---|
| `04_OWNER_ASSET_DROP/02_NATURE_FLORA_TREES_AND_ENVIRONMENT_GLB/flora/NativePineA.tree` | 67,860 B, `RBT1` header, unknown tool format | Not Godot-native; no importer known | HOLD (also technically unusable without converter) |
| `…/flora/NativeSpruceA.tree` | 56,700 B, `RBT1` | As above | HOLD |
| `…/flora/Rounded.tree` | 34,236 B, `RBT1` | As above | HOLD |
| `04_OWNER_ASSET_DROP/04_NATURE_TEXTURES_AND_SIDECARS/trees/NativePineA.obj` | OBJ, 186,846 B, 1,271 verts / 1,140 faces, no mtllib/usemtl | Untextured geometry; no UV/material proof | HOLD |
| `…/trees/NativeSpruceA.obj` | OBJ, 159,271 B, 1,065 / 928, no materials | As above | HOLD |
| `…/trees/Rounded.obj` | OBJ, 92,759 B, 642 / 568, no materials | As above | HOLD |
| `…/flora/bark.webp` | 256×256 RGB | Tileability unverified | HOLD |
| `…/flora/pine-bark.webp` | 256×256 RGB | As above | HOLD |
| `…/flora/boughs.webp` | 1024×1024 RGBA | Alpha foliage card candidate | HOLD |
| `…/flora/leaves.webp` | 1024×1024 RGBA | Alpha foliage card candidate | HOLD |
| `…/flora/broad.webp` | 512×256 RGBA | Broad-leaf card candidate | HOLD |
| `…/flora/fern.webp` | 384×384 RGBA | Fern card candidate | HOLD |
| `…/flora/grass.webp` | 512×512 RGBA | Grass card candidate | HOLD |
| `…/flora/views.webp` | 1536×1920 RGBA | Looks like a reference sheet, not a tileable texture | REFERENCE only |
| `…/PUT_NATURE_ASSETS_HERE.txt`, `04_…/PUT_NATURE_TEXTURES_HERE.txt`, `01_…/PUT_ONLY_THE_BMW_MODEL_HERE.txt`, `03_…/PUT_BMW_TEXTURES_HERE.txt`, `04_OWNER_ASSET_DROP/README_FIRST.txt` | Placeholder instructions | — | EXCLUDE |

Historical doc mentions (Apple Tree, Pine Tree, Bush, Boulder Large/Small) do
not prove presence; folder inspection above governs. No nature GLBs exist in
the package despite the folder name.

**Unblock path:** owner confirms source/licence per asset, or rebuild authors
fresh vegetation (preferred for Storybook Voxel Realism identity) and these
stay reference. Fresh CC0 sourcing is allowed only with per-asset records in
this register (source URL, licence, hash) before import.

## 3. Reference images — REFERENCE only, never shipped as textures

| Path | Type / size | Licence & provenance | Decision |
|---|---|---|---|
| `05_VISUAL_REFERENCES/physical_images/00_existing_generated_seven_biome_concept_moodboard.png` | 1672×941 PNG, 3,847,645 B | Owner-generated concept board per gallery doc; not authoritative geography | REFERENCE (province mood/palette) |
| `05_VISUAL_REFERENCES/physical_images/01_existing_blacksmith_3d_asset_reference_contact_sheet.jpg` | 960×1275 JPG, 224,195 B | Contact sheet of third-party-looking props; gallery says it does not authorise model reuse | REFERENCE (prop/material study) |
| `05_VISUAL_REFERENCES/REFERENCE_IMAGE_GALLERY.md` | 9,759 B curated links | Wikimedia Commons entries with per-image licences (e.g. CC BY 3.0 David Revoy bridge-village; CC0 forest village — verify live page before any reuse) | REFERENCE; any image actually shipped needs live licence re-check + attribution entry here |

## 4. Design/production documents — USE as authority, not game assets

| Path | Role |
|---|---|
| `02_CANONICAL_GAME_DESIGN/ELARUNE_THE_WORLDWEAVE_SINGLE_PLAYER_CREATIVE_BIBLE_V2.txt` (120,151 B) | Canon authority |
| `02_CANONICAL_GAME_DESIGN/ELARUNE_STEP1_PRESENTATION_CHARACTER_AND_PROGRESSION_ADDENDUM.txt` (21,068 B) | Approved addendum; conflicts logged in canon register |
| `01_MASTER_DIRECTIVE/ELARUNE_MUSE_FULL_GAME_MASTER_DIRECTIVE_V2.md` (140,981 B) | Production authority |
| `01_MASTER_DIRECTIVE/ELARUNE_MUSE_MASTER_DIRECTIVE_V1_ARCHIVE.md` (95,190 B) | Archive only |
| `~/workspace/elarune/VISUAL_DETAILING_MASTER_PROMPT.md` (11,232 B) | Presentation supplement; conflicts with Bible/Directive logged in VISUAL_SYSTEMS_PLAN |
| `~/workspace/user/files/ELARUNE_SUPERSEDING_CLEAN_SLATE_FULL_GAME_DIRECTIVE.txt` (24,349 B) | Superseding owner directive |
| `03_LATEST_PROJECT_STATUS/*` (4 status reports, visual fix prompt, technical reality note) | Historical cautionary evidence only (directive §2) |
| `06_TRACKERS_AND_TEMPLATES/*` (asset register template CSV, milestone tracker, QA checklist) | Templates; superseded by rebuild docs |
| `07_MUSE_HANDOFF/MUSE_KICKOFF_MESSAGE.txt`, `README_FIRST.md`, `PACKAGE_MANIFEST_SHA256.csv` | Handoff/manifest; manifest verified 23/25 (see gaps) |

## 5. Standing rules for new assets

1. Every imported asset gets a row here first: path, type, source, author,
   licence, SHA-256, decision. No row = no import.
2. CC0/CC-BY acceptable with attribution recorded; NC/ND assets never enter
   the campaign or commercial build; paid assets need owner approval.
3. No ripped/scraped/gate-bypassed assets; reference images stay reference.
4. Placeholder/blockout assets are labelled `PLACEHOLDER_` and tracked to
   replacement; excluded from visual acceptance (directive §5).
5. BMW stays sandbox-only under §8 until permission or licensed replacement.
