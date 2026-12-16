# ELARUNE: THE WORLDWEAVE — Step 1 architecture

Version 1.0 · 11 December 2026 · branch `step1/vertical-slice`

## Environment reality (important)

The Godot editor binary is **not present** in this AndroidHarness userspace
(`pkg_search godot` → no package; no system binary; no privileged shell available
to reach the Godot Android Editor's private data). Every file here is therefore
authored against the documented Godot 4.7 GDScript / scene-format contracts and
verified with a static project validator (`tooling/validate_project.py`), **not**
by running the engine. In-engine results are reported as `NOT RUN` wherever the
engine is required. See `reports/` for the measured statement.

## Scene flow

```
Boot.tscn ──(first launch / no intro_seen)──► IntroSequence.tscn ──► MainMenu.tscn
     └──────(returning)────────────────────────────────────────────► MainMenu.tscn

MainMenu (live 3D MenuPanorama + UI CanvasLayer)
  ├── Continue            → Hearthvale.tscn (restores save)
  ├── New Journey         → CharacterCreator.tscn (3D preview + UI)
  │        └── confirm    → new slot → Hearthvale.tscn
  ├── Load Journey        → SaveSlotsPanel (3 slots + corrupt recovery)
  ├── Settings / Accessibility → SettingsPanel (shared component)
  ├── Extras              → replay IntroSequence
  └── Credits

Hearthvale.tscn (world root)
  ├── WorldEnvironment + DayNight + Weather
  ├── Terrain (procedural heightfield, vertex-coloured, concave collider)
  ├── Kit-built landmarks: lodge + interior, street, farm, stream/bridge, ruin
  ├── Wayfarer.tscn (CharacterBody3D + CameraRig + procedural body)
  ├── NPCs (scheduled), wildlife, Rootbound Guardian
  └── HUD (CanvasLayer) → PauseMenu → Journal / Inventory / Progression / Settings
```

`SceneRouter` owns all transitions and a single fade overlay; it ignores re-entrant
`goto` calls and frees the outgoing scene with `queue_free()` before instancing the
next, so no duplicate audio, input handlers or 3D worlds can accumulate.

## Autoloads (deliberately only five)

| Autoload | Responsibility |
| --- | --- |
| `GameState` | Session truth: profile, appearance, inventory, XP, quest flags, world flags, clock, plus the signal bus. Also builds the `InputMap` actions at runtime (keeps `project.godot` free of fragile hand-written `InputEvent` literals). |
| `ThemeService` | Persisted player settings (`user://settings.json`), the four UI palettes, and the one `Theme` resource every screen shares. Never touched by game save data — UI choice survives save deletion. |
| `AudioService` | Creates the `Music / Ambience / SFX / UI / Voice` buses at runtime, owns the single music player, synthesises all original tones in code (`AudioStreamWAV`), persists volumes. |
| `SaveService` | Versioned, validated, atomic slot save/load with rolling backup and corruption recovery. |
| `SceneRouter` | Transition guard, fade, Android back-button routing. |

Everything else is scene-owned. No global mutable state is used where the scene is
a better owner (e.g. farm plots read/write `GameState.world`, the plot node itself
is disposable).

## Data conventions

`data/*.json` holds authored definitions; `GameData` (`scripts/core/game_data.gd`)
validates each file against an explicit field schema at boot and builds typed
`Resource` instances (`ItemDefinition`, `CropDefinition`, `QuestDefinition`,
`ResonanceDefinition`, `PoiDefinition`, `NpcScheduleDefinition`). Invalid data is
reported and skipped rather than crashing boot. JSON is used because it is
inspectable, diff-friendly and machine-validatable outside the engine.

Stable IDs only. Save files never contain `NodePath`s or resource paths from
untrusted strings: world objects are identified as `hearthvale.<kind>.<index>`
(e.g. `hearthvale.farm.3`), which is also the format used by `stable_id()`.

## Art direction implementation

STORYBOOK VOXEL REALISM is produced without external downloads:

* one procedural heightfield terrain, vertex-coloured by height, slope, moisture
  and path proximity, flat-shaded for a faceted "sculpted diorama" read;
* a small procedural architecture kit (`PropKit`) — foundation, timber frame,
  layered roof, windows, door, chimney, porch, lantern — shared materials, box
  colliders, chunky silhouettes;
* layered composition: near path/props → midground buildings and stream →
  distant unlit mountain silhouettes and a haze-coloured sky;
* custom `water.gdshader` (flow, depth tint, fresnel, shore foam, optional
  two-moon band) and `sway.gdshader` (vertex wind for foliage);
* controlled palette per UI theme, one shared `Theme`.

## Save format

`user://saves/slot_<n>.json` (schema 1), written to `slot_<n>.json.part` then
renamed, previous valid file copied to `slot_<n>.json.bak`. `SaveService.validate()`
checks `schema_version`, slot id, name, presentation, inventory integers and the
world-flag dictionary shape before anything is applied. A corrupt file is
reported with its exact reason and the `.bak` is offered for recovery.

The display name is **never** part of a path.

## Project display name

`application/config/name` was already `ELARUNE: THE WORLDWEAVE` in the baseline, so
no rename was performed and no `user://` path changed. No gameplay saves existed
before this step (`user://saves/` absent), so schema 1 starts clean with no
migration.
