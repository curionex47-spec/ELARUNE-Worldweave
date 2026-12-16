# ELARUNE Clean-Slate Rebuild — Visual Systems Plan

Date: 2026-12-17. Sources: Visual Detailing Master Prompt (read in full),
Superseding Clean-Slate Directive §5/§7/§9/§11, Creative Bible canon
(Storybook Voxel Realism; provinces Hearthvale, Blossomreach, Emerald Canopy,
Tideglass Coast, Embercrag, Frostsong Crown, Moonfen & Gloamroot + Skyrealm,
Underdeep; Resonances Bloom/Tide/Ember/Gale/Stone/Veil/Echo).
**Gap:** Visual Detailing Parts 01–03 were not found in uploads; this plan maps
the Master Prompt + directive §7 only and must be reconciled when they arrive.
Target: Godot 4.7.2, Mobile renderer, Android-first, offline, third-person.
Stable measured 30 FPS baseline first; 60 FPS only where measured.

## Authority conflicts in the Master Prompt (Bible/Directive prevail)

- "Use any CC0/PBR assets online" → per-asset licence register gate instead.
- Volumetric fog / desktop post / built-in `WaterBody` node / GLES3 wording →
  Mobile-renderer-safe techniques below; custom water shader, no assumed
  SSR/SSAO/SSIL/SDFGI/VoxelGI/volumetric fog.
- 30–60 FPS with everything reacting → tiered budgets, measured on device.
- `cac2297` tag, plural BMWs, car weather in campaign, APK/IPA showcasing
  everything, "perfect prompt = perfect game" → rejected; BMW sandbox-only.
- Disaster damage to player structures, wind stamina → not implemented
  without explicit design approval; disasters telegraphed, no permanent loss.
- Resonance-as-region palettes → province palettes govern; Resonances are
  systems, not colour locks or seven projectile colours.

## Architecture: EnvironmentDirector

One autoload `EnvironmentDirector` owning data-driven profiles (`.tres`):
`WindProfile`, `WeatherProfile`, `TerrainProfile`, `WaterProfile`,
`SkyProfile`, `DisasterProfile` (deferred, telegraphed events only).
It publishes global shader uniforms (`wind_dir`, `wind_strength`,
`gust_phase`, `wetness`, `time_of_day`, province palette tints) and drives
particle emitters, audio layers, and NPC/weather state signals. Deterministic
seeding per region+day so loads are reproducible. Fixed/time-scaled updates;
no frame-dependent physics. Per-scene nodes: `WindField` (analytic vector
field: base flow + gust noise + elevation/region modifiers + local Area3D
zones for valley/coastal currents), `CloudLayer`, `WaterBody` (custom),
pooled `ParticleEmitter` scenes, `MultiMesh` vegetation fields.

## System mapping to Mobile-feasible techniques

### Wind & atmosphere
- Analytic WindField sampled in vertex shaders via global uniforms + world
  position noise (no per-instance CPU updates). Grass/leaf cards bend with
  height-weighted offset; branches sway with phase by instance hash.
- Cloth (banners, ropes, chimes, tents): vertex-shader sway on authored
  meshes; no full cloth sim. Hair/cloak: bone/shader secondary motion only
  where readable; never hijack player input; no wind stamina.
- Particles (leaves, pollen, dust, seeds): GPUParticles3D, pooled, density
  by quality tier and distance; inherit wind uniform.
- Loose debris: few pooled RigidBody3D with small wind force, sleep/cull.

### Weather & natural events
- Explicit state machine: Clear→Breeze→Overcast→Rain→Storm→Clearing etc.,
  per-province plausibility table (ash only Embercrag, blizzard Frostsong,
  coastal storms Tideglass, mist Moonfen). Telegraphed transitions (sky,
  wind, audio, NPC caution) before intensity peaks.
- Rain/snow/ash: camera-following GPUParticles billboards, depth-faded;
  splash/ripple decals pooled near camera only.
- Wetness: global `wetness` uniform lerps roughness/albedo in shared
  materials; puddles = decal planes with ripple normal scroll, fade on dry.
- Lightning: VFX+delayed thunder audio at safe authored strike points;
  flash intensity accessibility-capped. Disasters (flood, rockfall,
  avalanche, dust storm) scripted, warned, non-destructive to player builds.

### Water
- Custom shader, no flat blue plane: depth-based colour (depth texture),
  flow-map normal scrolling for rivers, small analytic Gerstner sum (2–3
  waves) for coast/lake, shoreline foam from depth difference + noise,
  fresnel sky tint, wet bank darkening. Waterfalls: scrolling UV sheet +
  spray particles + mist billboards at plunge pool.
- Interaction: Area3D current zones apply force to player/debris; wading
  splash particles + ripple rings; floating debris simple buoyancy.
- No Navier-Stokes, no SSR; baked cubemap/sky reflection only.

### Terrain & ground detail
- Sculpted heightfield chunks (streamed by distance) with layered splat
  materials (grass/soil/path/rock/sand/snow) + macro variation to break
  tiling; authored banks, cliffs, roots, erosion streak decals, path wear.
- Ground clutter (stones, leaf litter, clover, flowers): MultiMesh with
  per-instance colour/phase variation, LOD + distance culling, wind sway.
- Footprints/disturbed grass: short-lived decal/particle pool near player,
  quality-gated.

### Vegetation & ecology
- Species library per province: distinct silhouettes (canopy, conifer,
  sakura, palm-like coast, ember scrub, frost pine, fen reeds), 3 LODs
  (mesh → simplified → billboard), MultiMesh instancing, alpha-scissor
  foliage cards with wind vertex shader, seasonal/Resonance state tint.
- Growth/restoration states swap instance sets/tints driven by game state;
  wildlife tied to habitat state (separate systems plan).

### Sky, lighting, materials
- ProceduralSkyMaterial/custom sky shader: gradient + stylised layered
  cloud billboards/shader shapes drifting with wind; stars at night;
  sun/moon discs. Cloud shadows: scrolling low-res projected texture
  multiply on terrain (no real cloud shadow maps).
- Day/night cycle driving DirectionalLight angle/colour, ambient sky
  energy, fog colour/density (depth fog only), per-province colour grade
  via Environment adjustments. Dawn/dusk warm, midday bright, indigo night.
- Stylised PBR: authored albedo + roughness variation, bevelled geometry,
  edge wear in textures; one directional shadow cascade budget, controlled
  shadow distance; emissive windows/lanterns; glow only on Medium/High.

### VFX & interactive details
- Resonance VFX colour-coded but systemic (Bloom growth motes, Tide
  currents, Ember embers, Gale streaks, Stone dust, Veil shimmer, Echo
  rings) — exploration/puzzle/restoration language, not projectile palette.
- Props with purpose+feedback: signs, chimes, waterwheel, bridges, doors,
  shutters, lanterns — wind/idle animation, interaction highlight, audio.
- Accessibility: caps/toggles for flash, camera shake, motion, particle
  intensity, text size/contrast (directive §9).

## Quality tiers & budgets (initial, to be measured)

| Tier | Foliage radius | Particles | Shadows | Water | Sky |
|---|---|---|---|---|---|
| Low | 35 m, billboard early | 25% | 1024, short range | flow normals only | gradient+2 cloud layers |
| Medium | 60 m | 60% | 2048 | +foam/depth colour | +cloud shadow texture |
| High | 90 m | 100% | 2048, longer range | +Gerstner coast | +extra cloud/VFX layers |

Budgets: draw calls, tris, texture memory, and frame time measured per tier
on real Android hardware before any FPS claim; headless/Xvfb captures are
visual evidence only, never performance proof.

## Visual benchmark scene (M2 gate, directive §5)

New scene from scratch, canonical setting (Hearthvale lodge/river composition
unless Bible order dictates otherwise), demonstrating: rich environment
composition; detailed building exterior + interior-facing construction;
≥5 distinct vegetation species + layered ground; properly modelled/rigged/
animated Wayfarer; convincing river/water treatment; atmospheric sky/clouds/
fog/lighting mood; interactable props with feedback; polished readable HUD.
Evidence: running-project captures (wide + close-ups: materials, vegetation,
character, water, building, UI), placeholder list separate from final assets.

Acceptance criteria (all must pass):
1. No resemblance to rejected prototype: no cube player, box-only houses,
   repetitive primitive trees, flat terrain/water, crude props, placeholder HUD.
2. Wind visibly moves grass, foliage, cloth, particles coherently in one
   gust; weather transition telegraphed and reversible.
3. Water shows depth colour, flow, foam contact, wet banks in close-up.
4. Materials read as stylised PBR under dawn/midday/dusk/night captures.
5. HUD readable at 1280×720 and small-phone aspect; safe areas respected.
6. Measured frame time/memory on target Android device per tier recorded;
   NOT RUN stated plainly until then.
7. Every asset in scene has a licence-register row; placeholders labelled.

## Placeholder policy

Blockout allowed only to prove layout/collision/scale. Every placeholder:
named `PLACEHOLDER_*`, flat magenta-grey material, tracked in the milestone
report with replacement task, excluded from benchmark/final visual gates,
never presented as finished. Final acceptance requires zero unapproved
placeholders in the benchmark region.
