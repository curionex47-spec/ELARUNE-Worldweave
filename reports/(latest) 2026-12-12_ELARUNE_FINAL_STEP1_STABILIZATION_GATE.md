# ELARUNE FINAL STEP 1 STABILIZATION GATE

| Field | Value |
| --- | --- |
| Date | 2026-12-12 |
| Task | Verification gate only — **not** the Step 1 Remake |
| Agent | AndroidHarness coding agent on Android 16 (API 36, arm64-v8a) |
| Godot available to this agent | **No** — no `godot` CLI binary in the Linux userspace |
| Godot version (owner's editor) | **4.7.2** (Godot Android Editor), Mobile renderer |
| Project | `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot` |
| Branch / HEAD | `step1/vertical-slice` / `05f4490` |
| Final decision | **DO NOT PROCEED to the Step 1 Remake yet** |

---

## 0. The blocker, stated first

This gate requires runtime evidence: a running scene, the Godot Output log, rendered
screenshots, an Android export and frame timings. **This agent cannot operate the Godot
Android Editor GUI**, and no Godot executable exists in the shell it can drive. Per the
task's own rule, the blocker is reported rather than converted into a PASS.

What this agent *could* verify, it did verify: the working tree, the Git state, the static
project validation, and the Godot import artifacts the owner's editor session left on disk.

**No screenshot was fabricated, no runtime count was invented and no expected value was
recorded as PASS.**

---

## 1. Project preservation

Nothing destructive was run: no reset, clean, rebase, force, checkout-overwrite, and no push.

| Item | Value |
| --- | --- |
| Branch | `step1/vertical-slice` |
| HEAD | `05f4490` |
| Other local branch | `main` at `38d8ac8`, tracking `origin/main` |
| Remotes | `origin` → github.com/curionex47-spec/ELARUNE-Worldweave (untouched) |
| Staged files | 0 |
| Unstaged modified | 17 |
| Deleted (unstaged) | 1 — the rotated `(latest)` report, renamed by the report convention |
| Untracked | 70 |
| Total `git status` entries | 88 |
| Preservation snapshot | commit `cac2297` created with `git stash create` (no refs, no file changes) |
| Working-tree hash before/after the snapshot | identical (`015e196a…`) |

Untracked inventory: 46 `*.uid`, 18 `*.glb.import`, 1 extracted `_painted.png` plus its
`.import`, and 4 report files. Every existing owner file is preserved.

To recover the snapshot as a branch if ever needed:
`git branch backup/pre-gate cac2297` (not done, so the repository is unchanged).

---

## 2. Ground collision and spawning

| Check | Status |
| --- | --- |
| Wayfarer stands on terrain | **NOT RUN** |
| Never falls through ground | **NOT RUN** |
| Ground snapping | **NOT RUN** |
| Fall guard | **NOT RUN** |
| Saved checkpoint spawn | **NOT RUN** |
| Fresh spawn | **NOT RUN** |
| Camera position correct | **NOT RUN** |

Code state (already committed): the terrain collision faces were rewound to Godot's
counter-clockwise convention, the checkpoint is clamped to sane terrain heights, spawn is
raycast-snapped, and a fall guard exists. **These are code facts, not runtime evidence.**

---

## 3. 3D asset pipeline

### Real import evidence from the owner's editor session

The editor's own artifacts are on disk (`.import` sidecars and `.godot/imported/`):

| Model | `valid` flag | Imported `.scn` produced |
| --- | --- | --- |
| hanging wall lantern | (none written) | **yes** |
| the other 17 models | **`false`** | **no** (only `.md5` stubs) |

**17 of 18 GLB imports failed inside Godot itself.** This is measured evidence, and it
confirms the diagnosed cause: those 17 declare `KHR_mesh_quantization` in
`extensionsRequired`, and the one that imported is the only one that does not.

### Counts

| Metric | Status |
| --- | --- |
| 18/18 models load | **NOT MEASURED** at runtime |
| 62 placements attempted | **NOT MEASURED** |
| Placements created | **NOT MEASURED** |
| Unexpected skips | **NOT MEASURED** |
| Objects visible | **NOT MEASURED** |
| Geometry/materials/scale/orientation | **NOT MEASURED** in engine |
| Clipping (furniture vs walls/floor) | **NOT MEASURED** |
| Collision generated where required | **NOT MEASURED** |

Dequantized runtime copies exist for all 18 models and were verified locally for geometric
equivalence (max deviation 2.98e-08), but **the editor has not imported them yet**, so
whether Godot accepts them is unproven.

The Godot Output log was **not available** to this agent.

---

## 4. Visual quality

| Required screenshot | Captured |
| --- | --- |
| 1. Main menu | **No** |
| 2. Character creator | **No** |
| 3. Wayfarer third-person | **No** |
| 4. First-person camera | **No** |
| 5. Daylight environment | **No** |
| 6. Night environment | **No** |
| 7. River and riverbank | **No** |
| 8. Hearthvale village | **No** |
| 9. Lodge exterior | **No** |
| 10. Lodge interior | **No** |

0 of 10 captured. No visual quality claim is made. The lighting, water, menu and avatar
changes from the previous run remain **NOT VERIFIED visually**.

---

## 5. Gameplay and saves

| Test | Status |
| --- | --- |
| Character movement | **NOT RUN** |
| Camera controls | **NOT RUN** |
| Third-/first-person switching | **NOT RUN** |
| Character creator preview | **NOT RUN** |
| NPC presence and interaction | **NOT RUN** |
| Save and load | **NOT RUN** |
| Checkpoint restoration | **NOT RUN** |
| Backup recovery | **NOT RUN** |

---

## 6. Android export

| Step | Status |
| --- | --- |
| Add `*.glb` to the export filter | **NOT RUN** (needs the editor's Export dialog) |
| Runtime GLB directory included | **NOT VERIFIED** |
| Android export produced | **NOT RUN** |
| Exported build launched | **NOT RUN** |

The project has no `export_presets.cfg`, so no preset exists to inspect or edit yet.

---

## 7. Performance

Average FPS, frame time, loading time, memory use and stutter: **NOT MEASURED**. No build
could be run on the device by this agent.

---

## 8. Static validation (the only automated result)

```
python3 tooling/validate_project.py  →  572/572 checks passed, 0 failed, 0 warnings
python3 tooling/test_licence_policy.py →  9 tests, OK
```

Static checks are not engine results and are not counted toward the gate.

---

## 9. Outstanding defects and risks

1. **17/18 GLBs do not import in Godot 4.7.2** (measured). The dequantized copies are the fix, but they are unproven until the editor imports them.
2. **The spawn fix is unproven in-engine.**
3. **Interior placements** are estimates and may clip.
4. **`*.glb` export filter** is not configured; without it the runtime loader cannot find the files in an exported PCK.
5. **No screenshots** of any visual change have ever been reviewed.

---

## 10. Owner actions required to close the gate

1. Open the project in Godot 4.7.2 so the `runtime/` GLBs import, then check `.import` `valid` flags and `.godot/imported/*.scn`.
2. Run `Hearthvale.tscn`, start a New Journey, and copy the `[Hearthvale] imported assets: …` line plus any `AssetKit:` warnings.
3. Stand on the ground, jump, and confirm no fall-through.
4. Capture the ten screenshots.
5. Test save, load, checkpoint and backup recovery.
6. Add `*.glb` to the export filter and export an APK, then launch it.
7. Record FPS and frame time on the device.

---

## 11. Final decision

**DO NOT PROCEED to the Step 1 Remake yet.**

None of the approval conditions has been demonstrated with real evidence:

| Approval condition | Evidence |
| --- | --- |
| Player reliably spawns and stays on terrain | none (NOT RUN) |
| 18/18 models and 62 placements work | contradicted: 17/18 imports failed in the editor |
| Rendered visuals acceptable | none (0/10 screenshots) |
| Lodge interior and placements correct | none |
| GLB assets survive Android export | none (NOT RUN) |
| Working tree safely preserved | **yes** — unchanged, snapshot `cac2297` recorded |

One of six is satisfied. The honest verdict is that the gate is open, and the next step is
the owner's editor session, not the Remake.
