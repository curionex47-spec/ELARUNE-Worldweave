# ELARUNE: THE WORLDWEAVE — Phase 1 Creative-Authority Reconciliation

**Report date:** 2026-12-11
**Agent:** DeepSeek V4.1 Flash 1017
**Project:** HimeshLara_Offline3D_Godot — `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot`
**Engine:** Godot 4.7.2 · GDScript · Mobile renderer · Jolt Physics
**Bible read:** `docs/design/ELARUNE_THE_WORLDWEAVE_SINGLE_PLAYER_CREATIVE_BIBLE_V2.txt` — 2,309 lines / 120,151 bytes, **read in full**

**Status:** Phase 1 COMPLETE. 7 source bundles reconciled, 33 files modified, 7 replacement ZIPs rebuilt and validated with zero parity problems. Nothing installed, nothing disabled, `project.godot` untouched, Production Step 1 **NOT STARTED**.

---

## 1. WHAT THE BIBLE ACTUALLY SAYS — AND WHERE I WAS WRONG

I read all 2,309 lines before editing anything. The compression below is what changed my decisions.

### Identity
An original, offline, **single-player** fantasy open-world life-simulation adventure RPG. **One** player-controlled protagonist — the **Wayfarer** — customisable, not a fixed hero, not a second character, not the owner's identity. Every other person and creature is AI-controlled. The bible states plainly that it *replaces the earlier Himesh-and-Lara, dual-protagonist, romance-centred concept in full*. There is no romantic pair resolution.

### Art direction — my earlier assumption was wrong
The target is **Storybook Voxel Realism**: stylised voxel-inspired architecture and chunky silhouettes, sculpted low-poly or voxel-hybrid terrain, hand-painted colour accents, expressive character forms, physically based material response and cinematic lighting — *"a beautiful fantasy diorama that the player can enter and explore at human scale."*

It must **not** be pure Minecraft block art, flat low-poly art, photorealistic AAA art, or a recreation of any supplied screenshot.

**Correction worth stating plainly:** in the previous readiness run I proposed *neutralising* the voxel references, on the assumption that a fantasy open world had outgrown voxel styling. The bible shows voxel-inspired art is **core**, not stale. I therefore kept and sharpened every voxel reference and removed only the narrow "voxel/hybrid **cozy**" and "**Stardew Valley + Minecraft**" framing, which genuinely misrepresents the target. Guessing would have damaged the art direction; reading first prevented it.

Regions may lean Japanese, alpine, pastoral, coastal, mystical, volcanic or ancient while sharing shape language, scale rules, material treatment and lighting.

### World and story (context used, not invented into skills)
A living **Worldweave** — roots, currents, sky branches, seasonal rhythms — connecting seven **Resonances** across seven provinces, each with its own ecological symptom. Regions include Japanese-inspired meadows and rice terraces, bamboo groves, coastal cliffs, volcanic ridges, wetlands, floating **Skyrealm** islands and the **Underdeep**. Antagonist: the **Stillwright**, preserving the world into stasis ("the Perfect Season"). **Echoforms** are memory-distorted life, some healable rather than killable. Wildlife is ordinary *and* fantastical; not every species is a combat target.

### Technical constraints confirmed
Godot 4.7.2 / GDScript / Mobile renderer, Android-first, offline APK target, no desktop PC assumed. External models may author systems at development time but must not be required by the shipped APK. No Sonniss audio to any AI service. Asset pipeline rules match the connectors exactly (verify licence per pack, validate archives, mark "integrated" only after in-scene testing).

---

## 2. METHOD — WHY THESE EDITS ARE SAFE

Before touching anything I created an uncompressed backup: `.harness/scratch/pre_elarune_bundles_backup.tar` (310 KB, 63 entries, all seven bundles).

Edits were applied by an exact-string script (`.harness/scratch/apply_elarune.py`) that **asserts each old string occurs exactly once** before writing, aborting rather than guessing. No regex, no bulk find-and-replace across unknown text.

**The strongest check:** I compared every one of the 25 core files against the backup for 21 technical/security/licence tokens — `confirm_download`, `confirm_recorded`, `confirm_import`, `owner_confirmed_free`, `100 MiB`, `250 MiB`, `MD5`, `SHA-256`, `realpath`, `symlink`, `manifest.json`, `robots.txt`, `CC0`, `Powered by Poly Haven`, `embeddings`, `EULA`, `project.godot`, `PROJECT_ROOT`, `licen`.

> **Result: 25 files compared · 25 changed · 0 token regressions.**

No safeguard, cap, gate, hash check or licence term lost a single occurrence. That is measured, not asserted.

---

## 3. CHANGE SUMMARY

### 3.1 Identity — 41 replacements
`Himesh & Lara — Offline 3D` → `ELARUNE: THE WORLDWEAVE`, then `Himesh & Lara` → `ELARUNE: THE WORLDWEAVE`.

Applied across SKILL.md, instructions.md, plugin.json descriptions, and — once I found them outside the original scope — the seven README.md files and the installation guide.

Zero `Himesh & Lara` remain in any shipped bundle file.

### 3.2 Art direction — 20 edits, bible-grounded

| Where | Before | After |
|---|---|---|
| workflow frontmatter | "Covers the voxel/hybrid art direction" | "Covers the Storybook Voxel Realism art direction" |
| workflow purpose | "into a stylised 3D voxel/hybrid cozy world" | "into ELARUNE's Storybook Voxel Realism style" |
| workflow §6 opening | "stylised 3D voxel/hybrid cozy space — life-sim warmth with sandbox freedom, and the Himesh & Lara story at its centre" | Full 11-line bible-derived statement of the game, Storybook Voxel Realism, its explicit non-targets, regional leanings, and a pointer to the bible as authoritative |
| workflow provider table | "matches the voxel look" | "matches the voxel block scale" |
| workflow scale rule | "a 2-voxel-wide doorway" | "a doorway narrower than the block scale" |
| workflow vocabulary | "Voxel-appropriate material vocabulary: weathered timber, bamboo, thatch…" | "Storybook Voxel Realism material vocabulary: weathered timber, carved stone, bamboo, thatch, clay and ceramic roof tile… crystal and metal" |
| workflow budget | "check against the voxel scale" | "check against the block scale" |
| workflow palette | "muted, warm, natural" | "regional palettes, rich but controlled — vivid colour that keeps clear value contrast and visual hierarchy" |
| workflow material | "low-ish specular, soft roughness variation" | "stylised, physically based response — tactile and distinct per material" |
| workflow silhouette | "chunky, readable forms" | "readable silhouettes … identifiable from a distance. Chunky forms" |
| polyhaven (full + concise) | "photoreal props that fight the stylised voxel look"; "this game is stylised voxel/hybrid" | "…fight the Storybook Voxel Realism look"; "this game targets Storybook Voxel Realism" |
| ambientcg (full) | "fight the voxel/hybrid art direction" | "fight the Storybook Voxel Realism art direction" |
| kenney (full + concise) | "suits a voxel/hybrid world"; "against the voxel/hybrid look" | "suits a Storybook Voxel Realism world"; "against the Storybook Voxel Realism look" |
| quaternius (full) | "this project's voxel/hybrid cozy art direction" | "this project's Storybook Voxel Realism art direction" |
| polyhaven instructions | "a stylised 3D voxel/hybrid cozy world (Stardew Valley + Minecraft feel)" | "ELARUNE: THE WORLDWEAVE, whose visual target is Storybook Voxel Realism … at human scale" |
| ambientcg instructions | "Prefer Japanese-countryside and village-survival material vocabulary" | "Prefer the bible's regional material vocabulary: Japanese-inspired meadow and rice-terrace timber … ceramic-tiled roofs" |

The three palette/material/silhouette refinements came from the bible's Visual Pillars (lines 237–248), not from preference.

### 3.3 Deliberately NOT changed

- **`HimeshLaraAssetConnector/1.0` User-Agent** (polyhaven SKILL.md line 21) — a protocol identifier, not art direction. Changing it alters network behaviour for zero game benefit.
- **`himesh-*` plugin names, MCP ids, directory names, `assets/external/` paths** — renaming breaks installed-plugin matching and every recorded manifest path.
- **`*_PROJECT_ROOT` values** — they must keep pointing at `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot`. The folder name is not the game title; the bible says so explicitly ("Do not rename… the working directory").
- **Every `server.js`** — verified byte-identical to source after packaging.
- **All licence, EULA, robots.txt, size-cap, MD5/SHA-256, containment, staging and AI-training-prohibition text.**
- **`installation/SKILLS_PLUGIN_REPORT.md`** (lines 80, 100) — a dated historical build report. Rewriting it would falsify a past finding. Flagged here instead of silently edited.

---

## 4. EVERY MODIFIED FILE — 33 total

**11 SKILL.md files** (± lines)

| File | + | − |
|---|---|---|
| `himesh-asset-library-skills/skills/asset-library-workflow/SKILL.md` | 28 | 15 |
| `himesh-asset-library-skills/skills/polyhaven-assets/SKILL.md` | 3 | 3 |
| `himesh-asset-library-skills/skills/ambientcg-assets/SKILL.md` | 2 | 2 |
| `himesh-asset-library-skills/skills/kenney-assets/SKILL.md` | 2 | 2 |
| `himesh-polyhaven-assets/skills/polyhaven-assets/SKILL.md` | 3 | 3 |
| `himesh-ambientcg-assets/skills/ambientcg-assets/SKILL.md` | 1 | 1 |
| `himesh-kenney-assets/skills/kenney-assets/SKILL.md` | 2 | 2 |
| `himesh-quaternius-assets/skills/quaternius-assets/SKILL.md` | 1 | 1 |
| `himesh-sonniss-audio/skills/sonniss-audio/SKILL.md` | 1 | 1 |
| `himesh-external-asset-skills/skills/quaternius-assets/SKILL.md` | 2 | 2 |
| `himesh-external-asset-skills/skills/sonniss-audio/SKILL.md` | 1 | 1 |

**7 instructions.md files**

| File | + | − |
|---|---|---|
| `himesh-polyhaven-assets/instructions.md` | 4 | 2 |
| `himesh-ambientcg-assets/instructions.md` | 3 | 3 |
| `himesh-kenney-assets/instructions.md` | 2 | 2 |
| `himesh-asset-library-skills/instructions.md` | 1 | 1 |
| `himesh-quaternius-assets/instructions.md` | 1 | 1 |
| `himesh-sonniss-audio/instructions.md` | 1 | 1 |
| `himesh-external-asset-skills/instructions.md` | 1 | 1 |

**7 plugin.json files** (description identity + version)

| File | + | − |
|---|---|---|
| `himesh-polyhaven-assets/plugin.json` | 3 | 3 |
| `himesh-ambientcg-assets/plugin.json` | 3 | 3 |
| `himesh-kenney-assets/plugin.json` | 3 | 3 |
| `himesh-quaternius-assets/plugin.json` | 3 | 3 |
| `himesh-sonniss-audio/plugin.json` | 3 | 3 |
| `himesh-asset-library-skills/plugin.json` | 3 | 3 |
| `himesh-external-asset-skills/plugin.json` | 3 | 3 |

**7 README.md files** (+1 −1 each) — `himesh-{polyhaven,ambientcg,kenney,quaternius,sonniss}-assets`, `himesh-asset-library-skills`, `himesh-external-asset-skills`

**1 installation guide** — `installation/INSTALLATION_GUIDE.md` (+1 −1)

Inside the seven bundles the diff totals **87 lines added, 72 removed across 32 files**; with the installation guide, **33 files**.

---

## 5. VERSION BUMPS — planned patch versions honoured

| Bundle | From | To |
|---|---|---|
| himesh-polyhaven-assets | 1.1.0 | **1.1.1** |
| himesh-ambientcg-assets | 1.1.0 | **1.1.1** |
| himesh-kenney-assets | 1.1.0 | **1.1.1** |
| himesh-quaternius-assets | 1.0.0 | **1.0.1** |
| himesh-sonniss-audio | 1.0.0 | **1.0.1** |
| himesh-asset-library-skills | 1.0.0 | **1.0.1** |
| himesh-external-asset-skills | 1.0.0 | **1.0.1** |

MCP server ids unchanged, so existing project-scoped `*_PROJECT_ROOT` environment configuration stays valid without reconfiguration.

---

## 6. REPLACEMENT ZIPS — `tooling/androidharness-plugins/exports/`

| Bundle | Version | Bytes | SHA-256 |
|---|---|---:|---|
| himesh-polyhaven-assets | 1.1.1 | 14,186 | `9caeeae2395d73b352db1c1e96c6e1d70d031345b646188da6f144a642e93205` |
| himesh-ambientcg-assets | 1.1.1 | 14,348 | `d87f53434b994d03279ac31f8a94b246f845a31e05ea639418de64890489238f` |
| himesh-kenney-assets | 1.1.1 | 14,521 | `601b5837a46642dee955a4c315816481958cc0a6e088f1a39c38fdeaac56eba6` |
| himesh-asset-library-skills | 1.0.1 | 24,374 | `8266057a6e82bcdb37b8fef5419fdb3ddb286b1bd6b44cab1154a895753c2305` |
| himesh-quaternius-assets | 1.0.1 | 15,498 | `6fd7411632dacf171df8fda06ff268ca2e7bce71759fb4617b9d925023e5fa44` |
| himesh-sonniss-audio | 1.0.1 | 15,918 | `4d2f32ad20da63426eea13b28c628e03cdf7bcd11993444d65619323cb230901` |
| himesh-external-asset-skills | 1.0.1 | 11,868 | `59991f95648dd6913ded68dff4212612583e08f15f0f57da394a307fb63250d6` |

### Validation performed — independent of the packaging scripts

| Check | Result |
|---|---|
| `package.py` (4 bundles) | **0 problems** — schema, paths, frontmatter, zip root, parity |
| `package_external.py` (3 bundles) | **0 problems** — incl. provider env inside `mcp` |
| `unzip -t` on all 7 | **7/7 OK** |
| `testzip()` per archive | no corrupt entries |
| Byte parity, archive vs source | **38 files checked, 0 mismatches** |
| `plugin.json` at archive root | 7/7 |
| Skill frontmatter `name` + `description` | **11/11 valid** |
| `server.js` identical to source | 7/7 (no code changed) |
| `*_PROJECT_ROOT` present and pointing at the project | 5/5 connector bundles |
| Stale `Himesh & Lara` inside any archive | **0** |

---

## 7. WHAT WAS NOT DONE — per your instructions

- **No plugins installed.** The seven 1.0.1/1.1.1 ZIPs are built and waiting in `exports/`.
- **No plugins disabled.** The four redundant global copies are still enabled.
- **`project.godot` untouched** — SHA-256 remains `7d9f27d639bacd4cc0cc657e3739ce0d1507fba95a19010763960fb537950156`, identical to the previous run. `config/name` still reads `HimeshLara_Offline3D_Godot`.
- **No directory renamed.**
- **No asset manifests modified** — polyhaven 7 entries, ambientCG 5 entries, unchanged.
- **No assets downloaded** — 8 asset files, same as before. One approved canary from the prior run remains the newest.
- **No game content** — no scenes, scripts, resources, terrain, characters, NPCs or gameplay.
- **Production Step 1 not started.**

Backup retained at `.harness/scratch/pre_elarune_bundles_backup.tar` (untracked, gitignore-pending) if you want any of this reverted.

---

## 8. REVIEW NOTES FOR YOU

1. **The bible confirms voxel is core.** If you had expected the voxel direction to be removed, this is the point to say so — the skills now say Storybook Voxel Realism, matching the document.
2. **`config/name` is still the old folder name.** Renaming it inside `project.godot` is a one-line change but affects window titles and save paths, so it waits for your decision.
3. **`installation/SKILLS_PLUGIN_REPORT.md`** retains two old-identity mentions as a dated historical record. Say the word if you would rather it be updated too.
4. **Installing the new versions** will require replacing the project-scoped plugins; the MCP ids are unchanged, so no env reconfiguration is needed.

**Awaiting your review before installing or disabling anything.**
