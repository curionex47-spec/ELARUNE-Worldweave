# ELARUNE Clean-Slate Architecture (M0)

Branch: muse/full-rebuild from 38d8ac8d3957ba62da58d9f650934c7757f66174 (main baseline).
Frozen: step1/vertical-slice (dcbc07c), muse/m1-stabilisation (f2a30d8), PR #1 open/unmerged.
No code, scenes, shaders, UI, generators or assets reused from the old implementation.

## Project root
`game/` — fresh Godot 4.7.2 project, Mobile renderer, Jolt, typed GDScript, offline.
Docs/reports/registers live outside `game/` in `docs/` and `reports/`.

## Layout (game/)
- project.godot, export_presets documented in docs (secrets never committed)
- scenes/ boot, menu, creator, world/<province>, interiors, ui
- scripts/ core (state, save, settings, audio, input), player, world
  (environment director, wind field, weather, water, terrain, vegetation,
  ecology), npc, quests, resonances, ui, tools (tests/validators)
- data/ JSON definitions (canon IDs only) validated at boot + in tests
- assets/ authored/imported with per-asset licence entries; placeholders
  prefixed `placeholder_` and tracked in the register
- shaders/ wind, water, foliage, sky, post (Mobile-safe only)

## Core systems
- EnvironmentDirector: single authority for time, weather state machine,
  wind field (direction/strength/gust/turbulence), profiles per province;
  publishes shader globals + signals; foliage/water/particles/audio subscribe.
- SaveService: versioned schema, atomic write + backup, migrations,
  corruption recovery; disposable-slot tests only.
- Data layer: typed definitions loaded from data/, canon-ID validation
  (seven Resonances Bloom/Tide/Ember/Gale/Stone/Veil/Echo).
- World streaming: province scenes chunked, MultiMesh vegetation,
  LOD/culling budgets per quality tier (Low/Medium/High).
- Player: third-person controller + camera, touch + gamepad + kb/mouse,
  accessibility (text size, contrast, shake/flash/motion toggles).

## Quality gates
Every milestone: branch+SHA, changed files, requirements met/outstanding,
actual test output, Godot import/runtime evidence, screenshots for visual
work, PASS/FAIL/BLOCKED/NOT RUN per gate. Headless != device; validator !=
gameplay; screenshot != performance.

## Milestones
M0 planning (this), M1 foundation, M2 visual benchmark + first region,
M3-M6 remaining provinces/Skyrealm/Underdeep + Resonances + narrative,
M7 integration/polish, M8 Android RC on physical hardware,
M9 BMW sandbox (licence-gated, isolated, non-commercial unless cleared).
