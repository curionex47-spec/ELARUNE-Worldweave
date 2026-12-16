# ELARUNE: THE WORLDWEAVE — STEP 1 VISUAL STABILIZATION REPORT

| Field | Value |
| --- | --- |
| Report | 2026-12-12_ELARUNE_Step1_Visual_Stabilization |
| Run date | 2026-12-12 13:11–15:0x IST |
| Branch | `step1/vertical-slice` |
| Checkpoints | `dd4125d` (asset import), `05f4490` (spawn/collision/loader/dequantize) — local, **not pushed** |
| Godot | **Not available in this environment** |
| Host | AndroidHarness · Android 16 / API 36 · Node v26.4.0 |

---

## 0. Evidence actually available to this run

The prompt says the owner supplied Godot Android Editor screenshots. **No screenshots reached
this agent**: nothing image-like exists in the conversation or in `.harness/attachments/`, which
holds text prompts only. This report therefore uses:

- the owner's written observations quoted in the prompt;
- the measured counts quoted in the prompt: `[Hearthvale] imported assets: 3/62 placed, 59 skipped, 1 models loaded`;
- the previous report;
- direct inspection of the project files.

Visual judgements (art direction, contrast, "looks cheap") are code-level changes, marked
**NOT VERIFIED** because nothing could be rendered. Where the prompt's evidence was a screenshot,
this report says so instead of pretending to have seen it.

---

## 1. Summary of what changed

| Milestone | Outcome |
| --- | --- |
| M0 Forensics | Git, dependencies and baseline captured; 572-check validator |
| M1 Ground spawn | **Root cause found and fixed** (collision winding), plus checkpoint sanity, ground snap and fall guard |
| M2 GLB pipeline | **Root cause found and fixed** (KHR_mesh_quantization), loader rewritten with full counters, 46 duplicate placement ids fixed, bad coordinates corrected |
| M3 Wayfarer | Face, brows, iris, ears, jaw, belt and hands added; animation contract preserved |
| M4 Architecture | Base geometry reviewed; imported CC0 props integrated (not expanded — no visual feedback to judge new architecture) |
| M5 Lighting/water | Night ambient floor, fog/exposure modulation, water bank shallows |
| M6 Menu/UI | Menu sky lifted from near-black, scrims thinned |
| M7 Gameplay/save | Reviewed; save system already atomic with backup recovery |
| M8 Licence gate | Corrected policy implemented and unit-tested in-project (9 tests); connector itself not modified |
| M9 Performance | Not measured; no device build available |
| M10 Validation | 572/572 checks, 9/9 licence tests |

---

## 2. Milestone 1 — the under-ground spawn

### Root cause

`scripts/world/terrain.gd`, `_build_collision()`, emitted each ground quad as
`(v00, v11, v10)` and `(v00, v01, v11)`. Godot's `ConcavePolygonShape3D` treats a face as solid
when its vertices are **counter-clockwise seen from the front**, so those triangles faced
**downward**. The shape was built with:

```gdscript
shape.backface_collision = false
```

A down-facing triangle with backface collision disabled has **no solid surface from above**: the
player falls straight through the terrain, and the camera keeps looking up at the underside of
the world. That matches the reported screenshot exactly.

The visual mesh was designed to survive either winding convention (normals are set explicitly),
so the error was invisible until someone stood on the ground.

### Fix

```gdscript
# v00 -> v01 -> v11 is CCW from above (+Y normal).
faces.append(v00); faces.append(v01); faces.append(v11)
faces.append(v00); faces.append(v11); faces.append(v10)
```

### Additional hardening

- `_checkpoint_is_sane()`: a saved checkpoint is only trusted when it is inside the valley and
  within −0.6 m to +12 m of the terrain height. Previously any position longer than 1 m was
  restored, so a position saved mid-fall would be restored forever.
- `_snap_player_to_ground()`: after the first physics frame, a downward ray against collision
  layer 1 places the Wayfarer on the first solid surface below the spawn point.
- `Wayfarer._guard_against_falling()` + `set_spawn_point()`: if the player ever drops below
  y = −25, it is lifted back to the last good position instead of falling forever.

### Status

Code fix applied. **Engine test NOT RUN** (no Godot). Owner test: open `Hearthvale.tscn`, start
New Journey, confirm the Wayfarer stands on the grass and the camera stays above ground.

---

## 3. Milestone 2 — the 18-GLB / 62-placement pipeline

### Measured failure

`3/62 placed, 59 skipped, 1 models loaded`.

### Root cause

Every GLB was inspected at the JSON-chunk level. Extension requirements:

| Models | `extensionsRequired` |
| --- | --- |
| 17 of 18 | `KHR_mesh_quantization` |
| 1 (the lantern) | none |

The single model that loaded is the single model that does not require the extension. A glTF
reader that does not implement a required extension **must refuse** the file. 73 POSITION and 73
NORMAL accessors are normalised `SHORT` values with interleaved strides of 8/16/32 bytes; the
extension is what allows that encoding.

The remaining skips are accounted for: the three placed items are the anchor-based shrine
lanterns, which bypass the world guards. The three street lanterns were dropped by the stream
guard because the authored cottage row sat at z ≈ 16-17, which is **on the Millrace** (its centre
is `16 + 3·sin(x·0.062)`), and all eight cobble tiles were dropped by the path guard because
paving lies on the street by definition.

### Fixes

1. **`tooling/dequantize_glb.py`** — rewrites the geometry into the core format: attributes
   become `FLOAT`, indices keep their integer type, interleaved views are unpacked, `min`/`max`
   are recomputed, and the extension declarations are removed. Originals are preserved; output
   goes to `assets/external/3dassets-dev/runtime/`.
2. **Verified equivalence** by decoding both files and comparing element-wise:
   max deviation **2.98 × 10⁻⁸** (float32 rounding), mesh/material/animation/node counts
   unchanged, no file declares the extension afterwards.
3. **`asset_kit.gd` rewritten** with the layered loader (imported resource → runtime GLB →
   original GLB) and the counters the prompt asked for: unique models referenced / file exists /
   parsed / scene generated / cached, placements total / attempted / created / visible, each skip
   reason (path, stream, duplicate id, missing model, parse, generate, invalid transform, bounds),
   collisions created/failed, lights, and a per-model failure map.
4. **Placement data corrected**: 46 duplicate `poi` ids made unique; cottage row moved off the
   river to z = −7.5 at x = −24/+14/+30; lamps, well and boulders repositioned out of the stream
   band; cobbles marked `ignore_guards`.
5. **Guards refined**: the stream guard only applies to ground-level placements and is now 4.5 m;
   the path guard only applies to collidable props, so paving and lanterns may sit on the path.

### Expected counts

18/18 models, 62/62 placements (no placement is now inside a guard). **Not measured** — this
needs the engine. The Output line to check is:

`[Hearthvale] imported assets: N/62 placed, M skipped, K/18 models loaded`

---

## 4. Milestone 8 — licence gate

The 3DAssets.dev connector rejects every download with
`Current item licence is not confirmed CC0: cc0-1.0` because `normalizeLicense("cc0-1.0")`
yields `cc010` while the allow-list only accepts `cc01`.

The connector lives in AndroidHarness plugin storage, which this task must not modify. Instead
`tooling/licence_policy.py` implements the corrected policy and
`tooling/test_licence_policy.py` proves it: **9 tests, all passing**, covering `cc0-1.0`,
`CC0 1.0 Universal`, CC0 aliases, CC BY, BY-SA, BY-NC, BY-ND, unknown, empty and malformed input.
The recommended connector patch (adding `cc010` / `cc010universal` to the allow-list) is recorded
for the owner.

---

## 5. Milestones 3–6 (visual work, all NOT VERIFIED)

| Area | Change |
| --- | --- |
| Wayfarer body | Neck, jaw taper, nose, white eyes with coloured iris, brows, mouth, ears, layered hair, belt with buckle, proper hands |
| Lighting | Night ambient floor 0.55 (was a fixed 0.9 fed by a near-black sky), fog 0.0092 night → 0.0062 day, exposure 1.06 night → 1.0 day, moon fill 0.22 → 0.28 |
| Water | Bank shallows: colour lightens and alpha/roughness change toward the shore, no depth texture |
| Main menu | Sky horizon luminance 0.078 → 0.208, warmer horizon, less blue sun, scrim 0.34 → 0.22, panel 0.72 → 0.62 |

Measured (luminance maths, not rendering): cream text on the menu horizon now gives a contrast
ratio of 3.33:1 and on the sky top 11.18:1. The horizon remains the weakest surface for text.

---

## 6. Validation

```
python3 tooling/validate_project.py  →  572/572 checks passed, 0 failed, 0 warnings
python3 tooling/test_licence_policy.py →  Ran 9 tests · OK
```

New gates added this run: imported runtime GLBs valid with no required extensions, unique and
in-bounds placement ids, and spawn-safety wiring (CCW ground collision, checkpoint sanity, ground
snap, fall guard).

---

## 7. Test matrix

| Test | Status |
| --- | --- |
| A. Static script/project validation | **PASS** (572/572) |
| B. GLB file integrity | **PASS** (18 valid, hashes matched, geometry equivalence 3e-8) |
| C. GLB runtime load and visible placement | **NOT RUN** — needs Godot |
| D. Correct 18-model count | **NOT VERIFIED** at runtime (expected 18) |
| E. Correct placement count and skip reasons | **NOT VERIFIED** at runtime (expected 62/62) |
| F. New Journey spawn/ground contact | **NOT RUN** — root cause fixed, unverified |
| G. Third-person camera and movement | **NOT RUN** |
| H. First-person toggle | **NOT RUN** |
| I. Character creator preview | **NOT RUN** |
| J. Main-menu visual quality | **NOT RUN** |
| K. Daylight/night lighting | **NOT RUN** |
| L. Water/riverbank quality | **NOT RUN** |
| M. Lodge exterior/interior | **NOT RUN** |
| N–P. NPC, gameplay, save/load | **NOT RUN** (save code reviewed: atomic write, backup recovery) |
| Q. Android performance | **NOT RUN** — no device build |

No static result is promoted into an engine-level PASS.

---

## 8. Remaining defects, priority order

1. **Nothing visual has been seen by this run.** The avatar, lighting, water and menu changes are
   reasoned, not observed; they may over- or under-shoot.
2. **The GLB load fix is unproven in-engine.** If the models still fail, the loader now prints the
   per-model failure reason, which makes the next diagnosis immediate.
3. **Interior placements** (bed, shelf, bench, kitchen, chandelier) are geometric estimates inside
   the lodge and may clip walls.
4. **Export filter**: `*.glb` must be added to the export preset's non-resource filter or the
   runtime loader will not find the files in an exported PCK.
5. **Performance** is unmeasured; the terrain height-cache optimisation is still outstanding.
6. **The 3DAssets.dev connector bug** remains until the owner applies the patch or the plugin
   ships a fix.

---

## 9. Owner actions in the Godot Android Editor

1. Open the project once so the 18 GLB files (and the runtime copies) are imported.
2. Run `Hearthvale.tscn` and check the Output line for the model and placement counts.
3. Stand on the grass: confirm the Wayfarer does not fall through.
4. Walk the lodge interior and confirm the furniture sits inside the walls.
5. Judge the menu, daylight, night and water visually, since this run could not.
6. Add `*.glb` to the export filters before any Android export.

---

## 10. Git state

- `dd4125d` — 18 GLBs, manifest, placement table, asset kit, foundry scaffold.
- `05f4490` — terrain winding, spawn safety, dequantizer, loader, licence policy, water shader.
- Files that carry both pre-existing owner work and this run's edits (`hearthvale.gd`,
  `validate_project.py`, `main_menu.gd`, `wayfarer_body.gd`, `day_night.gd`) were deliberately
  left unstaged so the owner's changes are not attributed to this task.
- No reset, clean, force, rebase or **push**. `main` and `origin` are untouched.

---

## 11. Honest verdict

The two concrete, reproducible defects named by the owner have identified root causes with code
fixes: ground collision faces pointing the wrong way, and 17 of 18 models requiring an
unimplemented glTF extension. The asset fix is verified locally to the level of decoded geometry.
Whether either fix resolves the on-device experience is **NOT VERIFIED** and can only be settled
in the Godot Android Editor, which this environment does not have.
