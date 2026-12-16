# ELARUNE: THE WORLDWEAVE — Requirements Matrix (Clean-Slate Rebuild)

Source: `ELARUNE_MUSE_FULL_GAME_MASTER_DIRECTIVE_V2.md` (§0–§41 incl. V2 Addendum), read in full 2026-12-17.

Milestone mapping per the superseding clean-slate directive (overrides the directive's internal M0–M7): **M0** planning, **M1** foundation, **M2** visual benchmark + first region, **M3–M6** full world, **M7** integration, **M8** Android RC, **M9** BMW sandbox. Where the directive's own milestone labels differ, this mapping governs scheduling; requirement content is unchanged.

Clean-slate rule: no reuse of the previous prototype's implementation, scenes, scripts, shaders, UI, procedural generators or old visual assets. Modules below are planned new modules.

Status of every requirement: **NOT RUN** (M0 planning phase; nothing implemented or tested yet under the rebuild).

Total requirements: **174**


## Governance

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-001 | Intro/§0 | Creative Bible is canon authority; addendum supplements; conflicts recorded, never silently rewritten; owner asked only on blocking irreversible decisions | `docs/CANON_REGISTER` | M0 | Canon register + conflict log reviewed | NOT RUN |
| REQ-002 | §0 | No fabricated tests/assets/exports; 'perfect' = highest demonstrable quality within engine/devices/licences | `process/QA` | M0 | Evidence attached to every claim | NOT RUN |
| REQ-003 | §0/§19 | Owner approval before destructive ops, publishing, spending, paid assets, credentials, signing keys, exposing private data | `process` | M0 | Approval records | NOT RUN |
| REQ-004 | §2.2/§28 | Reconnaissance before edits: tools/workspaces/repo/branch/HEAD verified live, not assumed from reports | `docs/M0_AUDIT` | M0 | M0 audit report with live state | NOT RUN |
| REQ-005 | §2.2 | Never git reset --hard / clean -fd / force-push / destructive rebase / bulk delete; repo stays private; no push without owner approval | `process/Git` | M0 | Git log/branch state | NOT RUN |
| REQ-006 | §23 | Exactly one '(latest) ' report; rotate prefix, never delete history; report contents per §23 checklist | `reports/` | M0 | ls reports/ shows one (latest) | NOT RUN |
| REQ-007 | §24 | 20 content-completeness registers with stable IDs, status states, evidence refs; no count inflation by duplication | `docs/registers/` | M0 | Register files exist + sampled | NOT RUN |
| REQ-008 | §22 | Autonomy/continuation: checkpoint + resume report at session limits; blocked subtask doesn't block unrelated work | `reports/` | M0 | Resume checkpoint present | NOT RUN |
| REQ-009 | §25/§40 | Three readiness claims distinguished (Playable RC / Android Release Ready / iPadOS Release Ready); no premature 'complete' | `process/QA` | M8 | Acceptance checklist signed off with evidence | NOT RUN |
| REQ-010 | §41 | First-response duties: files read/unread, repo connection truth, drop-zone inventory, M0 audit+tracker, checkpoint before edits, separate campaign/BMW workstreams | `docs/M0_AUDIT` | M0 | M0 report | NOT RUN |

## Canon

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-011 | §1.1 | Original fully-3D offline-first single-player fantasy open-world life-sim adventure RPG; one customisable Wayfarer | `game/core` | M1 | Boot-to-gameplay playthrough | NOT RUN |
| REQ-012 | §1.2 | Single-player only: no co-op/multiplayer/PvP/shared world/split-screen/second playable lead | `game/core` | M1 | Code/design review; no netcode | NOT RUN |
| REQ-013 | §1.2 | No Himesh-and-Lara / dual-protagonist / romance-centred main plot; NPC romances only as society | `narrative` | M0 | Canon register check | NOT RUN |
| REQ-014 | §1.2 | No mandatory internet/account/server/cloud AI/LLM/API/plugin in shipped game; all systems offline after install | `game/core` | M1 | Airplane-mode full-loop test | NOT RUN |
| REQ-015 | §1.2 | Original names/designs/maps/music/UI/creatures; references studied, protected expression not copied | `art/narrative` | M2 | Originality review vs references | NOT RUN |
| REQ-016 | §5 | Worldweave/First Weavers/Long Loss/Silent Season/Stillwright/Echoforms lore implemented as canon | `narrative/codex` | M3 | In-game codex + quest text review | NOT RUN |
| REQ-017 | §5.3 | Wayfarer arrival: double-moon reflection, bell beneath river, bridge collapse, Lodge, Resonance Compass | `quest/prologue` | M2 | Prologue playthrough recording | NOT RUN |
| REQ-018 | §5.4 | Stillwright intelligent/persuasive/tragic, revealed gradually, Perfect Season motive | `narrative` | M6 | Story beat checklist | NOT RUN |
| REQ-019 | §5.5 | Chapter structure Prologue + I–VII + Skyrealm + Underdeep + Final + postgame, each playable not just described | `quest/campaign` | M6 | Full campaign completion run | NOT RUN |
| REQ-020 | §5.5 | Ending: distributed governance choice, endings reflect restoration/choices, postgame playable, no coronation/romance resolution | `quest/finale` | M6 | Ending variants tested | NOT RUN |

## World

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-021 | §6.1 | ~35 km2 genuinely traversable surface (7x5km irregular), measured walkable area not bounding box | `world/terrain` | M6 | Traversable-area measurement report | NOT RUN |
| REQ-022 | §6.1 | Hearthvale ~6.0km2: town, Lodge/homestead, observatory, first Anchor, farms, sanctuary | `world/hearthvale` | M2 | Region acceptance walkthrough + screenshots | NOT RUN |
| REQ-023 | §6.1 | Blossomreach ~4.5km2 sakura highlands, bell network, festival square, sky dock | `world/blossomreach` | M3 | Region acceptance walkthrough | NOT RUN |
| REQ-024 | §6.1 | Emerald Canopy ~6.0km2 layered rainforest, canopy settlements, seed vault, root dungeon | `world/emerald_canopy` | M4 | Region acceptance walkthrough | NOT RUN |
| REQ-025 | §6.1 | Tideglass Coast ~5.0km2 islands, canals, drowned city, tidal caves, reefs | `world/tideglass` | M4 | Region acceptance walkthrough | NOT RUN |
| REQ-026 | §6.1 | Embercrag ~4.0km2 canyons, forge settlements, volcanic forge dungeon | `world/embercrag` | M5 | Region acceptance walkthrough | NOT RUN |
| REQ-027 | §6.1 | Frostsong Crown ~4.5km2 glaciers, observatories, archive, aurora | `world/frostsong` | M5 | Region acceptance walkthrough | NOT RUN |
| REQ-028 | §6.1 | Moonfen & Gloamroot ~5.0km2 luminous wetlands, mushroom forests, root tunnels | `world/moonfen` | M6 | Region acceptance walkthrough | NOT RUN |
| REQ-029 | §6.2 | Underdeep: distinct sub-regions (caves, rivers, crystal, buried cities, roots, fungi), not one tunnel | `world/underdeep` | M6 | Sub-region checklist + traversal test | NOT RUN |
| REQ-030 | §6.2 | Skyrealm: connected floating archipelago unlocked via several provinces | `world/skyrealm` | M6 | Unlock routes + traversal test | NOT RUN |
| REQ-031 | §6.3 | 1,044+ POIs: 8 hubs, 36 villages, 120 sites, 180 landmarks, 300 functional, 400 discoveries, stable IDs | `world/poi_db` | M6 | POI register count + sampled quality audit | NOT RUN |
| REQ-032 | §6.3/§35 | Each major POI: silhouette, purpose, route, interior/access, env story, ecology/soundscape, reward, persistent state | `world/poi` | M6 | POI quality-gate sample | NOT RUN |
| REQ-033 | §6.3 | Hybrid build: handcrafted heroes, modular kits, deterministic placement, curated interiors, anti-repetition variation | `world/gen` | M3 | Placement audit: no floating/blocked/duplicate landmarks | NOT RUN |
| REQ-034 | §6.4 | 40–60 deeply written named NPCs; 100–150+ wildlife species/variants; 70–100 monster families; 16–24 bosses (capacity permitting, honestly reported) | `content/registers` | M6 | Register counts vs actual in-game | NOT RUN |

## Gameplay

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-035 | §7 | Seven Resonances are environmental principles, not coloured projectiles; each: exploration+puzzle+restoration+combat/non-combat | `systems/resonance` | M3 | Per-Resonance use-case test matrix | NOT RUN |
| REQ-036 | §7 | Bloom: roots/bridges/grove revival/crop puzzles/vine binding/plant-creature calming | `systems/resonance/bloom` | M4 | In-engine ability tests | NOT RUN |
| REQ-037 | §7 | Tide: redirect water, waterwheels, authored water levels, tide routes, currents/lifts, memory pools | `systems/resonance/tide` | M4 | In-engine ability tests | NOT RUN |
| REQ-038 | §7 | Ember: forges/thermal mechanisms, melt, pressure, updrafts, material transformation | `systems/resonance/ember` | M5 | In-engine ability tests | NOT RUN |
| REQ-039 | §7 | Gale: wind currents/glide, sails/turbines/seed pods, sound trails, redirect projectiles, bird behaviour | `systems/resonance/gale` | M3 | In-engine ability tests | NOT RUN |
| REQ-040 | §7 | Stone: stabilise, shift mechanisms, fossils/minerals/inscriptions, authored platforms, foundation repair | `systems/resonance/stone` | M5 | In-engine ability tests | NOT RUN |
| REQ-041 | §7 | Veil: reflection/moonlight paths, real vs projection, dream states, concealed symbols, Echoform anchors | `systems/resonance/veil` | M6 | In-engine ability tests | NOT RUN |
| REQ-042 | §7 | Echo: memory fragments, tuning, sound-pattern compare, creature/machine traces, chronology | `systems/resonance/echo` | M2 | In-engine ability tests | NOT RUN |
| REQ-043 | §7 | Multi-Resonance combinations (Bloom+Tide, Gale+Echo, Ember+Stone, Veil+Tide, Bloom+Stone, Gale+Ember) | `systems/resonance` | M6 | Combination puzzle tests | NOT RUN |
| REQ-044 | §7 | Gradual unlock in safe tutorial spaces | `quest/tutorials` | M3 | Tutorial playthrough | NOT RUN |
| REQ-045 | §8.1 | Third-person default + seamless optional first-person, adjustable distance/sensitivity/FOV | `player/camera` | M1 | Camera test in interiors/exteriors | NOT RUN |
| REQ-046 | §8.1 | Walk/jog/sprint/jump/crouch/fall/land/climb authored routes/swim/glide; boats, mounts, lifts, ziplines etc. in authored sites | `player/controller` | M1 | Traversal test course | NOT RUN |
| REQ-047 | §8.1 | Responsive movement: accel/decel/turn/foot placement/jump arc/landing/blending; no sliding/snapping/jitter/tunnelling | `player/controller` | M2 | Visual + physics test recording | NOT RUN |
| REQ-048 | §8.1 | Camera collision/obstacle avoidance/slope/indoor behaviour | `player/camera` | M1 | Collision course test | NOT RUN |
| REQ-049 | §8.2 | Character creator: Unicode name+validation, male/female presentation, face/skin/hair/eyes/body/outfit, live 3D preview rotate/zoom/idle/walk | `ui/creator` | M1 | Creator flow test + persistence | NOT RUN |
| REQ-050 | §8.2 | Appearance cosmetic only; shared anim library only where skeleton verified; later appearance change if save permits | `player/profile` | M2 | Save/load appearance test | NOT RUN |
| REQ-051 | §8.3 | Farming: crop families, growth stages, seasons/climate, soil/moisture/sunlight, irrigation, greenhouses, decorative gardens, pollinators | `systems/farming` | M2 | Full crop cycle test | NOT RUN |
| REQ-052 | §8.4 | Farm animals: shelter/feed/water/wellbeing, names/temperament/affection/variants, gentle neglect, rescue/adoption, species anims | `systems/animals` | M3 | Animal care loop test | NOT RUN |
| REQ-053 | §8.5 | Gathering resource families + tools with upgrade tiers, non-punishing maintenance | `systems/gathering` | M2 | Gather/craft loop test | NOT RUN |
| REQ-054 | §8.5 | Crafting categories incl. tools/building/furniture/farm/boats/gliders/Resonance devices/storage/research | `systems/crafting` | M3 | Recipe coverage test | NOT RUN |
| REQ-055 | §8.5 | Cooking: discovered recipes, health/stamina/resistance, regional cuisine, not mandatory buff tax | `systems/cooking` | M3 | Cooking loop test | NOT RUN |
| REQ-056 | §8.5 | Economy: local goods/needs/specialties/trade routes, restoration/season price effects, no exploit loops | `systems/economy` | M4 | Economy simulation test | NOT RUN |
| REQ-057 | §8.5 | Collections + museum/display at Lodge/civic spaces | `systems/collections` | M4 | Collection UI + persistence test | NOT RUN |
| REQ-058 | §8.6 | Building: grid/snap modules, free decor placement, ghost preview, undo/redo, validation, readable costs | `systems/building` | M3 | Build/save/reload test | NOT RUN |
| REQ-059 | §8.6 | Homestead evolution lodge→home/field station/farm/workshop/kitchen/craft/naturalist centre | `world/homestead` | M3 | Restoration stage tests | NOT RUN |
| REQ-060 | §8.6 | Infrastructure restoration visibly changes routes/services/trade/ecology/festivals/dialogue; communities keep agency | `systems/restoration` | M4 | Before/after settlement test | NOT RUN |
| REQ-061 | §8.7 | Landmark-led navigation; incomplete map discovery; custom markers/notes | `ui/map` | M2 | Map discovery test | NOT RUN |
| REQ-062 | §8.7 | Resonance Compass: broad disturbances only, does not solve mysteries | `systems/compass` | M2 | Compass behaviour test | NOT RUN |
| REQ-063 | §8.7 | Journal/clue layering, fair solutions, no obscure random drops or auto-solving | `ui/journal` | M3 | Mystery chain playthrough | NOT RUN |
| REQ-064 | §8.8 | NPCs: full profile fields, schedules, weather/season/festival variation, needs, social graph, memory tags, personal arcs | `systems/npc` | M4 | NPC day-cycle observation | NOT RUN |
| REQ-065 | §8.8 | Offline NPC intelligence: authored dialogue + utility AI + BT/FSM, GOAP only where justified, no runtime LLM, sim tiers | `systems/npc_ai` | M4 | Offline NPC test + perf profile | NOT RUN |
| REQ-066 | §8.9 | Wildlife roster (ordinary + fantasy) and plants; habitat/temp/food/activity/nesting/weather per species | `systems/ecology` | M4 | Species behaviour sample tests | NOT RUN |
| REQ-067 | §8.9 | Habitat restoration changes density/flowering/pollination/animal presence | `systems/ecology` | M4 | Before/after ecology test | NOT RUN |
| REQ-068 | §8.10 | Combat: readable anticipation/impact/recovery; weapon families; light/heavy/dodge/block/parry if tested; stamina; telegraphs | `systems/combat` | M3 | Combat encounter tests | NOT RUN |
| REQ-069 | §8.10 | Non-combat resolutions: observe/distract/lure/habitat repair/calm Echoforms/stealth/weather/sound/ritual; difficulty assists | `systems/combat` | M3 | Peaceful resolution tests | NOT RUN |
| REQ-070 | §8.11 | Dungeon families; each major dungeon: entrance, navigation logic, hazard, puzzle language, secret, story, reward, soundscape, climax | `world/dungeons` | M5 | Dungeon completion tests | NOT RUN |
| REQ-071 | §8.11 | Puzzle types: sound/water/wind/light/season/creature/machinery/weight/chronology/multi-Resonance | `systems/puzzles` | M5 | Puzzle family tests | NOT RUN |
| REQ-072 | §8.12 | Nine named bosses with unique silhouette/arena/music/lore/tells/phases/consequence; calm/heal options where canon | `bosses/` | M6 | Boss encounter tests each | NOT RUN |
| REQ-073 | §36 | Quest graph: prerequisites/flags/stages/choices/consequences/trust/cutscenes/codex/markers-off/fail-retry/migration | `systems/quest` | M3 | Quest graph validation + playthrough | NOT RUN |

## UI

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-074 | §9 | Custom UI, no default Godot controls showing; readable/touch-friendly/responsive/accessible/cohesive | `ui/kit` | M1 | UI screenshot review all screens | NOT RUN |
| REQ-075 | §9.1/§36 | Skippable 20–40s in-engine intro cinematic, title reveal, replayable in Extras, persisted completion, low-graphics fallback | `ui/intro` | M2 | First-launch + skip + replay test | NOT RUN |
| REQ-076 | §9.2 | Real-time 3D menu panorama (not stream/full world), buttons Continue/New/Load/Settings/Accessibility/Extras/Credits/Exit | `ui/menu` | M1 | Menu flow test + screenshots | NOT RUN |
| REQ-077 | §9.3 | Creator UI per §9.3; name never used as file path | `ui/creator` | M1 | Creator + invalid-name tests | NOT RUN |
| REQ-078 | §9.4 | Male/female default palettes, same layout/contrast/logic, user-switchable independent of gender, central theme resource | `ui/theme` | M1 | Theme switch + persistence test | NOT RUN |
| REQ-079 | §9.5 | HUD: health/stamina, objective, prompt, time/weather, quick slots, compass cues, discreet notifications | `ui/hud` | M2 | HUD screenshot + gameplay test | NOT RUN |
| REQ-080 | §9.6/§31 | All screens/flows inventoried incl. empty/loading/error/confirm/focus states; consistent UI language | `ui/screens` | M4 | UI inventory checklist walkthrough | NOT RUN |

## Accessibility

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-081 | §9.7/§37 | Graphics/render-scale/texture/shadow/foliage/draw-distance/water/effects settings | `ui/settings` | M2 | Settings apply + persist test | NOT RUN |
| REQ-082 | §9.7/§37 | Audio buses master/music/SFX/ambience/voice/vehicle volumes | `audio/buses` | M2 | Volume persistence test | NOT RUN |
| REQ-083 | §9.7/§37 | Subtitles+captions, subtitle/text scaling, contrast, colour accessibility, no colour-only critical signals | `ui/accessibility` | M2 | Accessibility settings test | NOT RUN |
| REQ-084 | §9.7/§37 | Touch layout/size/opacity, sensitivity, camera invert, aim assist, left/right-handed, remappable where possible | `input/touch` | M2 | Touch layout test on device | NOT RUN |
| REQ-085 | §9.7/§37 | Reduced motion/flashes, simplified effects, UI animation controls, camera shake control | `ui/accessibility` | M2 | Reduced-motion test | NOT RUN |
| REQ-086 | §9.7/§37 | Combat assist/difficulty, puzzle hints, objective markers toggle, auto-pickup, haptics, tutorial reminders/replays | `gameplay/assists` | M4 | Assist toggles test | NOT RUN |
| REQ-087 | §37 | Safe areas/notch, landscape Android + iPad layouts, min touch targets, scalable typography, pause in single-player | `ui/layout` | M7 | Device layout screenshots | NOT RUN |

## Visual

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-088 | §1.3 | Storybook Voxel Realism: chunky readable forms, voxel-hybrid not Minecraft, sculpted low-poly, regional palettes, stylised PBR, cinematic lighting | `art/direction` | M2 | Visual benchmark scene approval screenshots | NOT RUN |
| REQ-089 | §1.3 | Not photoreal AAA / generic low-poly / plain cubes / sterile asset-store mix; cross-source assets unified (scale/colour/roughness/lighting/trim/palette) | `art/direction` | M2 | Asset unification review | NOT RUN |
| REQ-090 | §12.1 | Layered terrain, biome ground materials, blend masks/decals/edge breakup, collision matches visible surface | `world/terrain` | M2 | Terrain close-up screenshots + collision test | NOT RUN |
| REQ-091 | §12.2 | Rich swaying meadow grass: variants, wind sway w/ phase, density masks, MultiMesh, distant LOD, minimal overdraw, no per-blade physics | `env/grass` | M2 | Grass benchmark screenshots + FPS | NOT RUN |
| REQ-092 | §12.3 | Tree families with bark/branch/canopy/seasonal/wind/LOD; hero vs forest instancing; no clone forests | `env/trees` | M3 | Forest screenshots + perf | NOT RUN |
| REQ-093 | §12.4 | Dozens–hundreds flora species, silhouettes/growth/regional ecology, stable IDs + collection metadata | `env/flora` | M4 | Flora register + screenshots | NOT RUN |
| REQ-094 | §12.5 | Regional architecture kits + unique hero civic/landmark builds with interior logic | `env/architecture` | M3 | Settlement screenshots per region | NOT RUN |
| REQ-095 | §12.6 | Tiny prop detail libraries placed with readability/collision/occlusion/batching/distance awareness | `env/props` | M3 | Prop placement audit | NOT RUN |
| REQ-096 | §12.7 | Water: depth/shore fade/normals/Fresnel/specular/foam/flow/waterfalls/ripples/rain/swim volumes/underwater fog/tides | `env/water` | M2 | Water screenshots + swim test | NOT RUN |
| REQ-097 | §12.7 | Weather set (clear→storms/heat haze/magical) affecting visibility/plants/NPCs/creatures | `env/weather` | M3 | Weather state tests | NOT RUN |
| REQ-098 | §12.8/§33 | Sky: day/night, sun/moon/stars/clouds/haze/sunsets/aurora/regional palettes/story sky events, no expensive volumetrics everywhere | `env/sky` | M2 | Sky cycle screenshots | NOT RUN |
| REQ-099 | §33 | Shader set: terrain splat, wind foliage per-instance phase, stylised water, sky, stylised PBR, selective emissive/bloom, reflection fallback | `shaders/` | M2 | Shader compile + in-engine screenshots per tier | NOT RUN |
| REQ-100 | §33 | Lighting: baked/lightmap where practical, budgeted dynamic lights, no hundreds of shadow lights | `env/lighting` | M2 | Lighting perf profile | NOT RUN |
| REQ-101 | §18 | VFX set (sparks/fireflies/petals/wind/pollen/rain/water/Resonance/growth/heat/snow/crystal/telegraphs/impacts) readable + scalable | `vfx/` | M4 | VFX screenshots per quality tier | NOT RUN |

## Assets

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-102 | §10.1 | Only assets with clear role; modular families; hero detail vs mobile-optimised commons; .glb/.gltf runtime, .blend sources preserved | `assets/` | M1 | Asset register review | NOT RUN |
| REQ-103 | §10.1 | GLB header ≠ import proof: reimport in Godot, inspect errors/skeleton/materials, see in real scene | `assets/qa` | M1 | Import log + in-scene screenshot per asset batch | NOT RUN |
| REQ-104 | §10.2 | glTF metallic-roughness PBR maps correct (albedo sRGB, normal convention+mips, MR packing, AO, emissive, alpha restraint) | `assets/materials` | M2 | Material inspection sample | NOT RUN |
| REQ-105 | §10.2 | Texture budgets: 2K hero, 1K regular, 512/atlas small, 4K exceptional+profiled; compression/mips/atlases/shared materials | `assets/textures` | M2 | Texture size audit | NOT RUN |
| REQ-106 | §10.3 | Mesh standard: metre scale, pivots, transforms/forward axis, clean topology/normals, UV/texel density, separate collision, LOD/impostors | `assets/meshes` | M2 | Mesh QA checklist sample | NOT RUN |
| REQ-107 | §10.4/§32 | Rigged/animated where deforming; species clip sets; root-motion discipline; no empty/duplicate clips as proof; static mesh never called rigged | `assets/animation` | M3 | Animation coverage matrix + transition tests | NOT RUN |
| REQ-108 | §10.5 | Clear asset folder layout (or documented preserved convention) | `assets/` | M1 | Tree listing | NOT RUN |
| REQ-109 | §10.6 | Per-asset manifest: ID/source/licence evidence/date/paths/hash/size/counts/maps/rig/clips/LOD/collision/import+scene status/credits/mods | `assets/manifests` | M1 | Manifest completeness audit | NOT RUN |
| REQ-110 | §10.6 | Status pipeline identified→…→release-cleared, no skipped states | `assets/manifests` | M1 | Pipeline status audit | NOT RUN |
| REQ-111 | §29.2 | Nature folder scope only (flora/rocks/natural props); no furniture/buildings/weapons/characters/creatures/cars | `assets/nature_intake` | M1 | Intake inventory | NOT RUN |
| REQ-112 | §29.2 | Historical 3DAssets.dev candidates (Apple Tree/Boulder Large/Bush/Pine Tree/Boulder Small) are catalogue clues, not presence proof; licence rechecked per source | `assets/nature_intake` | M1 | Presence + licence verification | NOT RUN |
| REQ-113 | §29.3 | Sidecar integrity: filenames/structure preserved, .bin rename updates .gltf, duplicates/sizes/counts/import status recorded, sources immutable | `assets/intake` | M1 | Intake integrity report | NOT RUN |

## Licence

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-114 | §14 | 'Free to download' ≠ 'free to ship'; exact licence verified per exact asset/pack | `licence/register` | M0 | Licence register entries with evidence | NOT RUN |
| REQ-115 | §14 | Preferred CC0 sources (Poly Haven/ambientCG/Kenney/Smithsonian CC0) verified per asset; Quaternius QAL redistribution limits; per-item checks elsewhere | `licence/register` | M1 | Source licence snapshots | NOT RUN |
| REQ-116 | §14 | Official pages/APIs only; no aggressive scraping/login bypass/gate circumvention/bulk harvest | `process` | M1 | Acquisition log | NOT RUN |
| REQ-117 | §14 | No stolen/ripped commercial assets or questionable reuploads | `licence/register` | M1 | Provenance audit | NOT RUN |
| REQ-118 | §14 | CC-BY attribution+version; CC-BY-SA share-alike; avoid NC/ND conflicting with distribution/modification | `licence/register` | M1 | Credits screen check | NOT RUN |
| REQ-119 | §14 | No raw pack redistribution where prohibited; licence text preserved; private assets stay private | `licence/register` | M1 | Repo content audit | NOT RUN |
| REQ-120 | §14 | Owner approval before paid assets/subscriptions/API fees; no credentials to external sites/reports | `process` | M1 | Approval records | NOT RUN |
| REQ-121 | §13/§39 | Reference images mood/composition only; not textures/traced/extracted; gallery licence/attribution honoured; no fake physical library claims | `art/references` | M0 | Reference policy in art doc | NOT RUN |
| REQ-122 | §18/§34 | Audio original or individually verified licence; Sonniss/provider restrictions; no soundtrack rips | `audio/licence` | M3 | Audio manifest audit | NOT RUN |
| REQ-123 | §11 | BMW licence/brand/redistribution is a release gate; no invented licence; original kept private, not uploaded publicly/AI services unless permitted | `bmw/licence` | M9 | Licence evidence or BLOCKED status | NOT RUN |

## Technical

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-124 | §15 | Godot 4.7.2 Mobile renderer baseline; no Forward+-only assumptions (SSR/SSAO/SSIL/SDFGI/VoxelGI/volumetric fog) | `engine/rendering` | M1 | Renderer feature check + screenshots | NOT RUN |
| REQ-125 | §15.1 | Single principal sun, baked interiors, selective ReflectionProbes/lights, emissive+restrained glow, fog/colour/sky/water shaders | `engine/rendering` | M2 | Scene light audit | NOT RUN |
| REQ-126 | §15.1 | LOD/HLOD/occlusion/visibility ranges/MultiMesh/impostors; reduced overdraw/particles/draw calls; shared materials/atlases/compressed textures | `engine/perf` | M3 | Draw-call + frame profile | NOT RUN |
| REQ-127 | §16 | Hierarchical streaming region→tile→chunk, separate interiors/dungeons, Skyrealm/Underdeep separate layers, persistent world-state DB | `world/streaming` | M3 | Two-region streaming test, no stutter/corruption/memory blow-up | NOT RUN |
| REQ-128 | §16 | Deterministic seeds; async loading; no mass main-thread generation in gameplay; preload at transitions | `world/streaming` | M3 | Revisit-region determinism test | NOT RUN |
| REQ-129 | §16 | Simulation tiers nearby/regional/distant/unloaded for NPCs/creatures | `systems/sim_tiers` | M4 | Tier transition + cost profile | NOT RUN |
| REQ-130 | §16 | No double-precision coords by default on mobile; world centred, sensible coordinates | `world/streaming` | M3 | Coordinate precision check at world edges | NOT RUN |
| REQ-131 | §19 | GDScript, typed where appropriate, signals, testable services, data-driven, stable IDs, no giant scripts/magic numbers/duplication | `code/standards` | M1 | Code review + validator | NOT RUN |
| REQ-132 | §19 | No external runtime dependency without approval+offline fallback; paths inside project, references validated; secrets out of Git/reports | `code/standards` | M1 | Dependency + secret scan | NOT RUN |
| REQ-133 | §19.1 | Blender only via verified bridge ops; no arbitrary Python if rejected; .blend preserved, GLB validated+imported; honest workspace access claims | `tools/blender` | M1 | Bridge capability test record | NOT RUN |

## Performance

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-134 | §15.2/§33 | Low/Medium/High (+Very High only if measured) presets + battery saver; auto-recommend benchmark, player override | `engine/quality` | M2 | Preset switching test per tier | NOT RUN |
| REQ-135 | §15.2 | Stable 30 FPS baseline on owner's actual phone (8GB, SoC measured not guessed); 60 only after measuring stronger devices | `engine/perf` | M7 | Device FPS/frame-time log | NOT RUN |
| REQ-136 | §15.2 | Thermal stability over sustained session; iPad touch/safe-area/aspect/text/GPU tested separately | `engine/perf` | M7 | 15–30min thermal session log | NOT RUN |
| REQ-137 | §15.3 | Measured metrics recorded: avg/1% FPS, frame time, load times, RAM, bottlenecks, draw calls, import sizes, footprint, thermals, stutters, save latency | `qa/perf` | M7 | Performance report with raw numbers | NOT RUN |

## Save

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-138 | §17 | Save coverage: profile/appearance/position, inventory/equipment/skills/Resonances, homestead/crops/animals/storage, quests/clues/dungeons/bosses, NPC/settlement, restoration/routes/POIs, ecology, settings/accessibility | `save/` | M2 | Round-trip test per data class | NOT RUN |
| REQ-139 | §17 | Versioned saves, migration tests, atomic writes, backup recovery, corruption detection, multiple slots, clear status, safe exit | `save/` | M2 | Corrupt/interrupted-save recovery tests | NOT RUN |
| REQ-140 | §17 | Static definitions in data/resources; saves hold changes only; stable IDs for procedural content | `save/` | M2 | Save file inspection | NOT RUN |
| REQ-141 | §17/§20.3 | All gameplay works Wi-Fi/data disabled; no required API/network in main loop | `save/offline` | M7 | Airplane-mode full test | NOT RUN |

## Audio

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-142 | §18/§34 | Original audio identity: menu theme/sting, biome+layer ambience, day/night/weather, UI, movement/tools/combat, creature calls, boss motifs, festival/story cues | `audio/` | M4 | Audio event coverage checklist + listen test | NOT RUN |
| REQ-143 | §34 | Buses master/music/ambience/SFX/UI/voice/vehicle, sliders/mute/dynamic range, spatial audio selective, bounded players, captions, cutscene ducking | `audio/` | M4 | Bus/slider/caption tests | NOT RUN |

## Narrative

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-144 | §18/§36 | Cutscenes skippable, in-engine, subtitled, save-safe flags, replayable, no long unskippable sequences | `narrative/cutscenes` | M5 | Cutscene skip/replay/save tests | NOT RUN |

## BMW

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-145 | §11/§29 | Only ONE owner BMW GLB + nature GLBs in drop zone; other cars excluded, never requested/imported/scraped/reconstructed; 99 folder stays model-free | `bmw/intake` | M9 | Drop-zone inventory | NOT RUN |
| REQ-146 | §11/§29.3 | Original BMW + sidecars/licence evidence preserved untouched; work on copies; hashes labelled locally_computed; missing textures marked missing | `bmw/intake` | M9 | Hash + integrity report | NOT RUN |
| REQ-147 | §11/§30.1 | Inspection report before modification: hierarchy/meshes/counts/materials/UV/normals/dimensions/pivots/part separation/animations/damage | `bmw/inspection` | M9 | Inspection report | NOT RUN |
| REQ-148 | §11 | Identity (variant/year/trim/dimensions/rig/licence) only from evidence; else 'Owner BMW Vehicle 001' | `bmw/inspection` | M9 | Evidence-cited identity or placeholder name | NOT RUN |
| REQ-149 | §11/§30.2 | Merged parts not faked as rigged; non-destructive partitioning on copy only if reliable, else documented fallback | `bmw/assembly` | M9 | Part separation report | NOT RUN |
| REQ-150 | §11/§30 | Separate optional Garage/Driving Sandbox via Extras; never inserted into medieval campaign; lore integration needs separate owner approval; skippable, offline | `bmw/sandbox` | M9 | Mode entry/exit + campaign isolation test | NOT RUN |
| REQ-151 | §30.2 | Real vehicle physics: 4 wheel spin, steering, suspension travel, accel/brake/reverse/park, gearbox auto+manual, torque curve, engine braking/handbrake/diff/grip, surface friction, collision/recovery, assists, tuning changes real values | `bmw/physics` | M9 | Closed-circuit driving test recording | NOT RUN |
| REQ-152 | §30.2 | VehicleBody3D vs custom raycast benchmarked; chosen architecture documented; simple low-poly collision, not render mesh collider | `bmw/physics` | M9 | Benchmark report | NOT RUN |
| REQ-153 | §30.3 | Walk-around, door open, enter/seated/exit state machine, camera easing, safe exit placement, speed-threshold exit block | `bmw/interaction` | M9 | Entry/exit test recording | NOT RUN |
| REQ-154 | §30.4 | Chase/hood/cockpit (+garage orbit) cameras with settings, no sickness/clipping | `bmw/cameras` | M9 | Camera tests | NOT RUN |
| REQ-155 | §30.5 | Driving HUD bound to real sim data: speed km/h+mph, RPM, gear, NOS, indicators, touch throttle/brake/steering, safe areas, HUD-hide | `bmw/hud` | M9 | HUD-vs-sim value test | NOT RUN |
| REQ-156 | §30.6 | NOS: finite reservoir, bounded torque effect, heat/cooldown/refill, SFX/VFX, upgrades, no enter/exit exploit, optional/configurable | `bmw/nos` | M9 | NOS behaviour test | NOT RUN |
| REQ-157 | §30.7 | Paint/customisation where geometry allows, presets save/load, reset to original; no unlicensed sponsor logos | `bmw/garage` | M9 | Customisation persistence test | NOT RUN |
| REQ-158 | §30.7 | Part tuning (engine/exhaust/transmission/diff/brakes/tyres/suspension/weight/NOS) with IDs/levels/trade-offs/preview/persistence; no fake changes; no microtransactions | `bmw/tuning` | M9 | Before/after parameter + handling test | NOT RUN |
| REQ-159 | §30.8 | Layered vehicle audio (start/idle/RPM/shift/NOS/tyres/brakes/collision/door/horn/wind), interior filtering, sliders, licensed/original only | `bmw/audio` | M9 | Audio parameter test | NOT RUN |
| REQ-160 | §30.9 | Lights match state; exhaust/dust/spray/skid VFX capped+cleaned; cosmetic damage only if model supports, else omitted | `bmw/vfx` | M9 | State/VFX test | NOT RUN |
| REQ-161 | §30.10 | Garage interior + closed circuit (straights/curves/braking/slalom/elevation/gravel/resets), challenges, local records, tutorial, pause | `bmw/track` | M9 | Circuit + challenge completion | NOT RUN |
| REQ-162 | §30.11 | Vehicle acceptance gate all PASS or unsupported-with-owner-agreement before 'complete' | `bmw/qa` | M9 | §30.11 checklist with evidence | NOT RUN |

## QA

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-163 | §20 | Every milestone test classified PASS/FAIL/BLOCKED/NOT RUN with evidence (output/screenshot/log/hash/metric) | `qa/` | M1 | Milestone test reports | NOT RUN |
| REQ-164 | §20.1 | Boot/UI tests: parse-clean open, intro skip/no-replay, menu title/panorama, every button, creator+name validation, palettes, settings persist, pause/safe exit | `qa/boot_ui` | M2 | Boot/UI test report | NOT RUN |
| REQ-165 | §20.2 | Player/world tests: grounded spawn, no fall/teleport/camera-under-map, movement/camera/interaction, textured scaled world, no floating props, interiors | `qa/world` | M2 | World test report + screenshots | NOT RUN |
| REQ-166 | §20.3 | Systems tests: inventory→Resonances, save/load, offline, no network in loop | `qa/systems` | M4 | Systems test report | NOT RUN |
| REQ-167 | §20.4 | Asset tests: GLB import, materials/skeleton/clips, scale/axis/origin/collision/LOD, skipped placements classified, export paths, licences/credits | `qa/assets` | M3 | Asset QA report | NOT RUN |
| REQ-168 | §20.5 | Full-game tests: region identity/routes, prologue→ending, seven Resonances used, fair bosses, restoration saved, postgame | `qa/full_game` | M7 | Full playthrough report | NOT RUN |
| REQ-169 | §20.6/§38 | Android APK from real pipeline, install/launch on target phone, touch/safe-area/aspect, sustained perf/thermal, airplane mode | `build/android` | M8 | APK hash + device test report | NOT RUN |
| REQ-170 | §20 | Static validator/preview/APK filename/editor-open never substitute for in-engine/device proof | `qa/` | M1 | Evidence standard in reports | NOT RUN |

## Build

| ID | Source | Requirement | Planned module | Milestone | Test / evidence needed | Status |
|---|---|---|---|---|---|---|
| REQ-171 | §21.1/§38 | Android export: runtime assets in PCK/filters verified, package/version/orientation/permissions, no source-only bloat, debug signing first, production key only with owner approval | `build/android` | M8 | Export log + PCK listing | NOT RUN |
| REQ-172 | §21.1 | Deliverables: APK, source, export config, build log, version, hash, device report, known issues (AAB optional) | `build/android` | M8 | Release bundle checklist | NOT RUN |
| REQ-173 | §21.2/§38 | iPadOS: iOS-compatible, no unabstracted Android-only APIs, preset+Xcode handoff; signed IPA only with real macOS/Xcode+credentials, never fabricated, no secrets in chat | `build/ios` | M8 | IPA verified or BLOCKED statement | NOT RUN |
| REQ-174 | §38 | Package/bundle IDs only after owner approval; build size/hash/version/signing/engine/device/date/issues recorded | `build/` | M8 | Build record | NOT RUN |

## Top risks (from the directive itself)

1. **Content scale vs. capacity (§6.3/§6.4/§35):** 35 km², 1,044+ POIs, 40–60 deep NPCs, 100–150+ wildlife, 70–100 monster families, 16–24 bosses. The directive itself hedges several counts with "where feasible/capacity allows" — the register must report honest counts, never inflated duplicates (§24).
2. **Mobile performance (§15):** rich grass, water, foliage, streaming and sim tiers on an 8 GB phone with unconfirmed SoC; stable 30 FPS + thermal stability is unproven until device measurement. Mobile renderer lacks SSR/SSAO/SSIL/SDFGI/VoxelGI/volumetric fog — visual targets must use supported alternatives.
3. **BMW licence + geometry (§11/§30):** redistribution/derivative/brand rights are a release gate; merged-part models may make doors/wheels/steering non-separable. Sandbox is therefore M9 and must never block the campaign.
4. **Asset licence provenance (§10.6/§14):** every shipped asset needs exact-licence evidence; "free to download" traps (NC/ND, QAL redistribution limits, per-item variance) can invalidate content late if intake discipline slips.
5. **iPadOS IPA toolchain (§21.2/§38):** signed IPA requires macOS/Xcode + owner credentials; without it the honest status is "source-compatible / IPA BLOCKED", regardless of game completeness.
6. **Streaming/sim complexity (§16/§8.8):** deterministic chunks + four simulation tiers + persistent world state is the highest technical-risk system; data corruption or memory blow-up here fails M3's gate and everything after it.
7. **Story completeness (§5.5/§36):** eleven playable arcs with choices, endings and postgame; any softlock or unfinishable quest is a release blocker (§40).
8. **Animation coverage (§10.4/§32):** Wayfarer/NPC/wildlife/creature/boss/environment/vehicle clip matrices are large; shared-rig retargeting only where anatomy/skeleton verified.

