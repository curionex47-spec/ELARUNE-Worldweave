# ELARUNE: THE WORLDWEAVE — PRODUCTION STEP 1 — IMPLEMENTATION REPORT

**Date:** 11 December 2026
**Branch:** `step1/vertical-slice`
**Baseline commit:** `38d8ac8` — *chore: initial commit — ELARUNE project baseline*
**Engine target:** Godot 4.7.2, GDScript, Mobile renderer, Jolt physics
**Report file:** `reports/(latest) 2026-12-11_ELARUNE_Production_Step1_VerticalSlice.md`

---

## 0. READ THIS FIRST — the verification ceiling of this run

**The Godot engine binary is not installed in this environment.** Verified, not assumed:

| Check | Result |
| --- | --- |
| `pkg_search godot` | `No packages found matching 'godot'` |
| `which godot godot4 Godot` | no output |
| `find / -maxdepth 6 -iname "*godot*"` outside the project | nothing |
| `pm list packages` (243 packages) | no package containing `godot` |
| Privileged shell for the Godot Android Editor's private data | **unavailable** — `shell access="shizuku"` returned *"Shizuku is unavailable; reconnect it before retrying."* Wireless ADB is paired but not connected, and no privileged runner initialised during this run |

**Consequence:** *nothing in this report claims the game runs.* Every engine-dependent
result is reported as **NOT RUN** with the reason. What *was* actually executed is the
static project validator (`tooling/validate_project.py`), which parses every GDScript
file, every scene, every data file and the autoload wiring, and reports **247/247 checks
passed**. That is a real, reproducible result — and it is a *floor*, not proof of playability.

The honest position: **Step 1 is IMPLEMENTED but UNVERIFIED IN-ENGINE.**

---

## 1. Git status

```
branch:  step1/vertical-slice   (created from main at 38d8ac8, checked out)
remote:  origin https://github.com/curionex47-spec/ELARUNE-Worldweave.git
push:    NOT PERFORMED — the master prompt forbids pushing without owner approval
baseline: untouched (main still at 38d8ac8)
```

Working tree before this run already contained the owner's report rotation from the
previous session (`D "reports/(latest) 2026-12-11_ELARUNE_GitHub_Baseline.md"` plus three
untracked report files). Those are preserved untouched.

---

## 2. Files created / modified

### Modified (2)
| File | Change |
| --- | --- |
| `project.godot` | `run/main_scene`, five autoloads, landscape orientation, 1280×720, mobile renderer settings, shadow quality, audio/gui defaults |
| `docs/design/STEP1_ARCHITECTURE.md` | new architecture + environment-reality document (counted below) |

### Autoloads (5)
`scripts/autoload/game_state.gd`, `theme_service.gd`, `audio_service.gd`,
`save_service.gd`, `scene_router.gd`

### Core data layer (9)
`scripts/core/`: `item_definition.gd`, `crop_definition.gd`, `quest_definition.gd`,
`resonance_definition.gd`, `poi_definition.gd`, `npc_schedule_definition.gd`,
`theme_palette.gd`, `palette_library.gd`, `game_ids.gd`, plus `game_data.gd`
(validating loader).

### Player (3)
`scripts/player/wayfarer.gd`, `wayfarer_body.gd`, `camera_rig.gd`

### World (7)
`scripts/world/`: `geo_batch.gd`, `world_materials.gd`, `prop_kit.gd`, `terrain.gd`,
`day_night.gd`, `world_prop.gd`, `hearthvale.gd`

### Inhabitants (5)
`scripts/npc/resident.gd`, `scripts/wildlife/bird.gd`, `hare.gd`, `moth_field.gd`,
`scripts/creatures/guardian.gd`

### Interface (12)
`scripts/ui/`: `ui_kit.gd`, `item_icon.gd`, `paper_background.gd`, `pulse_ring.gd`,
`touch_controls.gd`, `hud.gd`, `pause_menu.gd`, `settings_panel.gd`, `boot.gd`,
`intro_sequence.gd`, `main_menu.gd`, `character_creator.gd`

### Shaders (2)
`shaders/sway.gdshader`, `shaders/water.gdshader`

### Scenes (6)
`scenes/boot/Boot.tscn`, `scenes/intro/IntroSequence.tscn`, `scenes/menu/MainMenu.tscn`,
`scenes/character_creator/CharacterCreator.tscn`, `scenes/player/Wayfarer.tscn`,
`scenes/world/Hearthvale.tscn`

### Data (7)
`data/items.json` (9 items), `crops.json` (1 crop), `recipes.json` (2 recipes),
`quests.json` (2 quests, 11 authored steps), `resonances.json` (7, only Echo unlocked),
`locations.json` (7 POIs), `npc_schedules.json` (3 residents × 3–4 schedule entries)

### Tooling (1)
`tooling/validate_project.py` — 247-check static project validator

**Totals:** 42 GDScript files · 8,732 lines of GDScript · 210 lines of JSON authoring ·
104 lines of shader source · 6 scenes.

---

## 3. Milestones

| # | Milestone | Status | Notes |
| --- | --- | --- | --- |
| 0 | Safe branch, identity, architecture notes | **DONE** | Branch created and checked out; `config/name` was already correct in the baseline, so **no rename** and **no `user://` path change** |
| 1 | Data resources + 5 autoloads | **DONE** | JSON → validated typed Resources; GameState / ThemeService / AudioService / SaveService / SceneRouter |
| 2 | Wayfarer model, controller, camera, touch input, interaction | **DONE (code)** | 3rd↔1st person, spring arm, joystick + look + contextual button, nearest-target scan |
| 3 | Character creator + 4 UI themes | **DONE (code)** | Live SubViewport preview, name validation, male/female presentation, palette switch |
| 4 | Intro cinematic + live 3D main menu | **DONE (code)** | 28 s skippable 4-beat prologue; drifting diorama menu with all specified entries |
| 5 | Hearthvale environment | **DONE (code)** | Enterable lodge (real doorway + interior hearth/bed/bench), 3 houses, street, well, bell, 4 farm beds, Millrace + water shader, broken→repaired bridge, mill wheel, Weeping Shrine + 3 lanterns, overlook, distant tower |
| 6 | Gameplay loop | **DONE (code)** | Gather → craft → repair → puzzle → restore; XP/levels; journal; POIs; farm plant/water/grow/harvest; rest; autosave |
| 7 | NPC & wildlife | **DONE (code)** | 3 scheduled residents with contextual dialogue; 4 birds, 1 hare, 6 month-lights |
| 8 | Puzzle + guardian + progression + audio | **DONE (code)** | 3-lantern ordered puzzle with reset-on-wrong-order; non-lethal guardian calm; 5 audio buses; all SFX/music synthesised in code |
| 9 | Save/load, validation, report | **DONE** | Schema v1, atomic write, rolling backup, corrupt-file recovery, report rotation |
| — | **In-engine verification of any of the above** | **NOT RUN** | No Godot binary — see §0 |

---

## 4. Scene tree overview

```
Boot.tscn                                   (Control)  first-launch identity card, 1.8 s, skippable
 └─ IntroSequence.tscn                      (Node3D)   28 s, 4 subtitle beats, single continuous camera
     └─ MainMenu.tscn                       (Node3D)   diorama + CanvasLayer UI
         ├─ CharacterCreator.tscn           (Node3D)   form + SubViewport preview
         ├─ MainMenu → SaveSlots overlay    (Control)  3 slots, corrupt reasons, backup recovery
         └─ Hearthvale.tscn                 (Node3D)   THE SLICE
             ├─ HearthvaleTerrain (Terrain) — GroundMesh / Millrace / GroundBody / DistantHills
             ├─ DayNight — WorldEnvironment, Sun, MoonLight, MoonAsh, MoonEmber, Rain
             ├─ VillageStatic — Batch_matte / Batch_wood / Batch_stone / Batch_gloss /
             │                  Batch_foliage / Batch_glow_warm + Collision + SmokePlume
             ├─ Prop_* (28 WorldProps: wood, stone, herb, resin, plot×4, hearth, table,
             │           relic, bed, bench, home_door, bell, well, sign×5, bridge,
             │           lantern×3, shrine_bowl, ShrineLanterns)
             ├─ Resident_mira / _halden / _sefa
             ├─ Bird_0..3, Hare, MothField, RootboundGuardian
             ├─ Wayfarer (CharacterBody3D) — Body (WayfarerBody) + CameraRig
             │                                (SpringArm → ThirdPerson, FirstPerson)
             └─ HUD (CanvasLayer 10) — TopBar/Objective, ClockChip, Toasts, Prompt,
                                       PulseRing, Modals (crafting/dialogue), PauseMenu,
                                       TouchControls
```

**Draw-call design:** the entire static village is merged into one mesh per material
group by `GeoBatch`; colliders are merged into one `StaticBody3D`. Expected static-world
cost is roughly a dozen draw calls rather than several thousand. The terrain is a single
flat-shaded merged mesh with a coarser concave collider.

---

## 5. How to launch (owner)

1. Open the Godot **Android Editor**, then *Import* → the project folder
   `…/documents/HimeshLara_Offline3D_Godot` (if already imported, just open it).
2. The project opens on `scenes/boot/Boot.tscn` (set as `run/main_scene`).
3. Press ▶ (Play). First run: identity card → prologue → main menu → **New Journey**.
4. On a phone, hold the device **landscape**. Left thumb = stick, right side drag = look,
   „Use“ appears when something is in reach.
5. To jump straight into the world later: **Continue** on the menu, or open
   `scenes/world/Hearthvale.tscn` and run that scene (it self-seeds a profile if none exists).

---

## 6. Test results

Legend: **PASS** = executed here with a real result · **NOT RUN** = requires the engine.

| # | Test | Result | Evidence / reason |
| --- | --- | --- | --- |
| 1 | GDScript bracket balance, all 42 files | **PASS** | validator: 42/42, string/comment aware |
| 2 | Indentation policy (tabs only), all 42 files | **PASS** | 42/42 |
| 3 | `res://` reference existence, all scripts | **PASS** | 42/42 |
| 4 | Unique `class_name` registry | **PASS** | 47 types indexed (42 classes + 5 autoloads) |
| 5 | Static/member resolution (`Foo.bar`, autoload members) | **PASS** | every referenced member exists |
| 6 | `Input` action references resolve to declared actions | **PASS** | 14 actions declared, 0 unknown |
| 7 | `.tscn` ext_resource existence | **PASS** | 6/6 scenes |
| 8 | `.tscn` node parent integrity | **PASS** | 6/6 scenes |
| 9 | `project.godot` main scene + 5 autoload scripts exist | **PASS** | |
| 10 | Data JSON parses, ids unique | **PASS** | 7/7 files |
| 11 | Recipe / crop / quest cross-references to item ids | **PASS** | 0 dangling |
| 12 | `GameIds.ITEM_*` constants all present in `items.json` | **PASS** | 9/9 |
| 13 | GDScript type-inference hazards (`var x := <Variant>`, a hard compile error) | **PASS** | 42/42 files; this check found and removed 3 real risks during the run |
| 14 | Report rotation (exactly one `(latest)`) | **PASS** | see §9 |
| 15 | **Project boots in Godot** | **NOT RUN** | no engine binary |
| 16 | **Scene tree instantiates without error** | **NOT RUN** | no engine |
| 17 | **Player movement / camera / jump feel** | **NOT RUN** | no engine |
| 18 | **Touch controls on device** | **NOT RUN** | no engine, no device session |
| 19 | **Save → quit → reload → continue** | **NOT RUN** | no engine |
| 20 | **Corrupt save recovery** | **NOT RUN** | logic + validator written, unexecuted |
| 21 | **NPC schedule across a day boundary** | **NOT RUN** | no engine |
| 22 | **Guardian/puzzle completion persists** | **NOT RUN** | no engine |
| 23 | **Frame time, memory, thermal** | **NOT MEASURED** | no engine |

**Nothing in rows 15–23 may be described as working. They are unverified.**

---

## 7. Known defects and risks (all unverified in-engine)

These are ordered by the probability that they break the first play session. They were
found by re-reading the code, not by running it.

1. **Autoload access from `static` functions (highest risk).**
   `UiKit` was deliberately rewritten to remove every autoload reference from its static
   helpers: it now reads mirrored statics (`UiKit.palette`, `UiKit.font_scale`,
   `UiKit.theme_cache`) pushed by `ThemeService._rebuild()`, and routes sound through
   `SceneTree.root.get_node_or_null("AudioService")`. Only that one lookup remains.
   *If the editor reports any remaining static-context autoload error, it will be there.*
2. **`GeoBatch` winding.** Every triangle is oriented against an explicit intended normal
   at emit time, so a wrong corner order cannot produce invisible faces — but the
   assumption that Godot treats *clockwise* as front-facing is untested here.
   *Repro:* load Hearthvale; if the world renders inside-out, flip the test in
   `GeoBatch.tri()` (`if nn.dot(want_normal) > 0.0` → `< 0.0`).
3. **Terrain build cost.** `height_at()` is called ~12× per visual vertex; the slice
   builds 6,400 quads + a 63×63 collider grid. Estimate 1–3 s of one-time main-thread
   work on a mid-range phone, hidden behind the scene fade. *Mitigation if it stutters:*
   cache the height grid in a `PackedFloat32Array` during `_build_ground()` and reuse it
   for colour, normals and collision.
4. **`SubViewport` preview** in the character creator uses `own_world_3d = false` so the
   root's lights apply. If the preview renders black in the editor, set
   `_viewport.own_world_3d = true` and move the lights into the viewport.
5. **Bridge geometry vs. carve.** The repaired deck sits at
   `max(height(10.5,12.4), height(10.5,20.4)) + 0.35`; if the player clips the deck edge it
   is a placement tweak in `_build_repaired_bridge()`, not a logic error.
6. **Farm growth pacing** uses `MINUTES_PER_SECOND = 3.0` (a 24-hour day in 8 real
   minutes), so a 30-in-game-minute sunroot matures in ~10 real seconds once watered.
   Tuning, not a defect.
7. **Dialogue/crafting modals hide the touch controls** while open. Intended, but it means
   the player cannot move mid-conversation — verify that this reads as intentional.

No defect listed above has been observed; each is a reasoned risk statement.

---

## 8. Assets and licence provenance

| Asset class | Source | Licence status |
| --- | --- | --- |
| 3D geometry (terrain, village, characters, creatures, props) | Generated at runtime by `GeoBatch`/`PropKit` from code | Original work, no third-party content |
| Materials/shading | `StandardMaterial3D` + two original `.gdshader` files | Original work |
| Icons, paper grain, ornaments, pulse ring | Drawn with `_draw()` at runtime | Original work |
| All audio (UI, SFX, ambience, music bed) | Synthesised into `AudioStreamWAV` from maths in `audio_service.gd` | Original work |
| Fonts | Godot's built-in default font, scaled per setting | No bundled font file |
| `assets/external/*` | **Untouched.** Both `manifest.json` files remain the empty baseline records | **No download was performed in this run** |

**Provider gates honoured:** no Poly Haven / ambientCG / Kenney / Quaternius / Sonniss
request was made. No `confirm_download`, no `owner_confirmed_free`, no archive extraction.
The Sonniss "no AI training" rule is therefore trivially satisfied — no audio was uploaded,
analysed or embedded. The game contains **no** runtime network calls.

The Credits screen states this plainly: all art, audio and interface surfaces are generated
in engine code, and all names and places are original to this project.

---

## 9. Report rotation

* Archived (prefix removed, contents byte-for-byte): `reports/2026-12-11_ELARUNE_Provider_Permission_Packages.md`
* New latest: `reports/(latest) 2026-12-11_ELARUNE_Production_Step1_VerticalSlice.md`
* Verified: **exactly one** file in `reports/` begins with `(latest) `.

---

## 10. Owner actions still required

1. **Open the project in the Godot Android Editor and press Play.** This is the only way
   to convert §6 rows 15–23 from NOT RUN into real results. Check the editor's Output
   panel for parse errors first — those will be the fastest signal.
2. **Decide on the studio identity line** shown on the Boot card. It currently reads
   *"an original world · single player · offline"* with no invented studio name, so no
   third-party or fictional branding was introduced on your behalf.
3. **Approve or decline a remote push.** Everything is committed locally on
   `step1/vertical-slice`; `main` and `origin/main` are untouched.
4. **Mobile profiling session** (frame time, memory, thermal) when a build runs — the
   acceptance gates require real device numbers that this environment cannot produce.

---

## 11. Can the game be played from boot through the vertical slice?

**NOT VERIFIED.** The complete chain is authored and statically validated —
Boot → Prologue → Menu → New Journey / Creator → Hearthvale → gather → craft → repair
bridge → shrine lantern puzzle → guardian calms → restoration → save/load — but no line of
it has been executed by the engine in this environment. Claiming otherwise would be false.

---

## 12. Exact next continuation task

> **Step 1 verification pass (in the Godot Android Editor):**
> Open the project, run `Boot.tscn`, and clear parse/runtime errors in this order:
> (a) any GDScript compiler error, (b) `GeoBatch` face winding, (c) the `SubViewport`
> creator preview, (d) terrain build hitch. Then walk the acceptance list in §6 rows
> 17–22 and record measured numbers. No new features until those rows read PASS.

After that, the first *content* task should be the lodge interior dressing and the farm
worker loop (Sefa harvesting alongside the player), because they are what turn the slice
into a place rather than a demo.
