# ELARUNE: THE WORLDWEAVE — Production Step 1 Readiness Audit

**Report date:** 2026-12-11 (local IST) · 2026-12-10T19:34Z
**Agent:** DeepSeek V4.1 Flash 1017
**Project:** HimeshLara_Offline3D_Godot — `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot`
**Engine:** Godot 4.7.2, GDScript, Mobile renderer, Jolt Physics
**Scope:** Preparation and readiness only. **Production Step 1 NOT started.**

**Overall:** 3 phases PASS, 1 phase BLOCKED (bible absent), 2 phases PENDING your approval. One real write was performed — the approved canary — and it verified cleanly.

---

## PHASE 1 — CREATIVE AUTHORITY · **BLOCKED**

### 1.1 Bible inspection — FAIL (file absent)

`ELARUNE_THE_WORLDWEAVE_SINGLE_PLAYER_CREATIVE_BIBLE_V2.txt` **does not exist on this device.**

Searched:
- workspace root, `documentation/`, `reports/` — no match
- `/storage/emulated/0` recursive to depth 4 for `*worldweave*` and `*elarune*` — the only hit was the orientation brief `ELARUNE_FABLE_PLUGIN_SKILLS_ORIENTATION_TEST_V2_REPORT_ROTATION.txt` in `Download/`
- parent `documents/` tree — no bible

I did **not** invent a creative direction to fill the gap. You chose "wait for me to upload the bible", so no bundle edits were made this run.

### 1.2 Authoritative document status — PENDING

The bible must be uploaded before any art-direction rewrite. Until then the only authoritative facts in hand are from the brief: single-player fantasy open world, one customisable protagonist (the Wayfarer), no multiplayer/co-op/second lead, no Himesh-and-Lara storyline, Godot 4.7.2 Mobile.

### 1.3 Stale-reference audit — PASS

All 11 skills and all 7 plugin instruction files were grepped in the source bundles under `tooling/androidharness-plugins/`. **40 stale lines** found.

**SKILL.md — 29 lines across 11 files**

| File | Stale lines |
|---|---|
| `himesh-asset-library-skills/skills/asset-library-workflow/SKILL.md` | 4, 9, 14, 22, 54, 141, 142, 145, 163 |
| `himesh-asset-library-skills/skills/polyhaven-assets/SKILL.md` | 4, 10, 35, 212 |
| `himesh-polyhaven-assets/skills/polyhaven-assets/SKILL.md` | 5, 9, 21\*, 75 |
| `himesh-asset-library-skills/skills/ambientcg-assets/SKILL.md` | 4, 35 |
| `himesh-asset-library-skills/skills/kenney-assets/SKILL.md` | 4, 37 |
| `himesh-kenney-assets/skills/kenney-assets/SKILL.md` | 4, 70 |
| `himesh-external-asset-skills/skills/quaternius-assets/SKILL.md` | 4, 19 |
| `himesh-external-asset-skills/skills/sonniss-audio/SKILL.md` | 4 |
| `himesh-ambientcg-assets/skills/ambientcg-assets/SKILL.md` | 5 |
| `himesh-quaternius-assets/skills/quaternius-assets/SKILL.md` | 4 |
| `himesh-sonniss-audio/skills/sonniss-audio/SKILL.md` | 4 |

\* Line 21 is the HTTP `User-Agent` string `HimeshLaraAssetConnector/1.0`. This is a **protocol identifier, not art direction**. It is deliberately excluded from the proposed edits — changing it touches working network code for zero game benefit.

**instructions.md — 11 lines across 7 files**

| File | Stale lines |
|---|---|
| `himesh-polyhaven-assets/instructions.md` | 4, 63, 66 |
| `himesh-ambientcg-assets/instructions.md` | 4, 71 |
| `himesh-kenney-assets/instructions.md` | 4, 80 |
| `himesh-asset-library-skills/instructions.md` | 3 |
| `himesh-quaternius-assets/instructions.md` | 4 |
| `himesh-sonniss-audio/instructions.md` | 4 |
| `himesh-external-asset-skills/instructions.md` | 4 |

**Also found (not counted above):** all 7 `plugin.json` `description` fields name "Himesh". Cosmetic only; a version bump accompanies any rebuild anyway.

**Additional stale identity outside the plugins:** `project.godot` line `config/name="HimeshLara_Offline3D_Godot"`. **Not changed** — editing project settings is outside this permission envelope and would rename the project. Flagged for your decision.

### 1.4 Proposed changes — PASS (summary prepared, nothing applied)

Four categories. The governing principle: **remove stale claims, invent no new ones.**

**Category A — identity strings (mechanical, safe)**
- `Himesh & Lara Godot project` → `ELARUNE: THE WORLDWEAVE Godot project`
- `Himesh & Lara — Offline 3D` → `ELARUNE: THE WORLDWEAVE`
- `# Asset library workflow — Himesh & Lara` → `# Asset library workflow — ELARUNE: THE WORLDWEAVE`

**Category B — stale art-direction assertions (replace claim with pointer)**

Current `asset-library-workflow` §6, lines 141–142:
> The world is a stylised 3D voxel/hybrid cozy space — life-sim warmth with sandbox freedom, and the Himesh & Lara story at its centre.

Proposed:
> The world's art direction is defined by `ELARUNE_THE_WORLDWEAVE_SINGLE_PLAYER_CREATIVE_BIBLE_V2` — a single-player fantasy open world with one customisable protagonist, the Wayfarer. That document is authoritative; re-read it before applying the rules below. Do not assume any earlier voxel/cozy framing.

Same treatment for `voxel/hybrid` in the workflow frontmatter (9), purpose (22) and provider table (54); and for `voxel` in `polyhaven-assets` (10, 35, 75, 212), `kenney-assets` (37, 70), `ambientcg-assets` (35) and the three instruction files (63/66, 71, 80).

**Category C — voxel-specific scale language (neutralise, keep the rule)**
- L145 `A photoreal door texture on a 2-voxel-wide doorway reads wrong` → `A photoreal door texture on a door frame narrower than its real-world span reads wrong`
- L153 `Voxel-appropriate material vocabulary` → `Stylised-appropriate material vocabulary`
- L163 `check against the voxel scale` → `check against the target silhouette scale`

**Category D — explicitly preserved, untouched**

Tool names, parameters and return shapes · `confirm_download` / `owner_confirmed_free` / `confirm_import` / `confirm_recorded` gates · 100 MiB per-file and 250 MiB per-run caps · MD5 and SHA-256 verification · `realpath` containment and symlink-escape rejection · `.part`-then-rename atomic writes · manifest schemas and append-only discipline · staging/extraction safety · CC0 and `Powered by Poly Haven` attribution · Kenney robots.txt no-scrape policy · Quaternius per-pack licence gate · Sonniss EULA v2.0 AI-training prohibition and no-standalone-redistribution rule · all `server.js` code (zero code changes) · all `assets/external/` destination paths.

**Version plan if approved:** patch bump only — polyhaven/ambientcg/kenney 1.1.0 → 1.1.1, quaternius/sonniss/skill-bundles 1.0.0 → 1.0.1. MCP ids unchanged, so your existing `*_PROJECT_ROOT` env configurations stay valid.

### 1.5 Bundle edits and replacement ZIPs — PENDING

**Not performed**, by your instruction. No file inside any source bundle was modified. No ZIP rebuilt. The seven existing archives in `tooling/androidharness-plugins/exports/` are untouched.

---

## PHASE 2 — PLUGIN HOUSEKEEPING · **PASS**

### 2.1 Five project-scoped connectors active

| Connector | Version | Scope | MCP id | State |
|---|---|---|---|---|
| himesh-polyhaven-assets | 1.1.0 | Project | `himesh-polyhaven` | on |
| himesh-ambientcg-assets | 1.1.0 | Project | `himesh-ambientcg` | on |
| himesh-kenney-assets | 1.1.0 | Project | `himesh-kenney` | on |
| himesh-quaternius-assets | 1.0.0 | Project | `himesh-quaternius` | on |
| himesh-sonniss-audio | 1.0.0 | Project | `himesh-sonniss` | on |

Plus the two project-scoped skill plugins: `himesh-asset-library-skills` 1.0.0 and `himesh-external-asset-skills` 1.0.0. All 27 tools answered in the orientation run; nothing has changed since.

### 2.2 Redundant global installations — 4 identified

| Plugin | Global | Project | Recommendation |
|---|---|---|---|
| himesh-polyhaven-assets | 1.1.0 | 1.1.0 | **Disable global** — same version, pure duplicate |
| himesh-ambientcg-assets | **1.0.0** | 1.1.0 | **Disable global** — older pre-fix build |
| himesh-kenney-assets | **1.0.0** | 1.1.0 | **Disable global** — older pre-fix build |
| himesh-asset-library-skills | 1.0.0 | 1.0.0 | **Disable global** — same version, duplicate |

### 2.3 Recommendation — disable only, never uninstall

Turning the four globals **off** leaves the project-scoped copies as the single source of truth. Nothing is deleted, nothing is uninstalled, environment configuration is untouched, and it is reversible in one toggle. The 1.0.0 ambientcg/kenney builds are the generation that carried the project-root bug — they are the highest-value items to switch off.

**Not acted on.** `disable` requires your approval per the tool contract, and you asked me to stop at preparation.

---

## PHASE 3 — WRITE-PATH CANARY · **PASS**

### 3.1 Important pre-existing finding

The write path was **already proven before this run**:

- `assets/external/polyhaven/textures/yellow_plaster_02/yellow_plaster_02_Diffuse_1k.jpg` — 647,343 bytes, real JPEG 1024×1024, on-disk MD5 `633b0c9fb1c6511fb20444278c9a4666` matching the manifest's expected **and** actual values exactly.
- `assets/external/ambientcg/materials/Wood099/Wood099_1K-JPG.zip` — written five times, consistent SHA-256 `0079225a…7558`.

So this canary is a **fresh dated confirmation**, not a first proof. Reported plainly rather than presented as new evidence.

### 3.2 Approved canary — exact parameters

| Field | Value |
|---|---|
| Asset ID | `gravel_ground_01` |
| Variant | `Diffuse` · `1k` · `jpg` |
| Expected size | 954,257 bytes stated by provider (932 KiB) |
| Provider MD5 | `ee99ef89fb50cfeb198db369bb7151f0` |
| Destination | `assets/external/polyhaven/textures/gravel_ground_01/` |
| Licence | CC0 1.0 Universal (asset content) · API use requires visible **"Powered by Poly Haven"** |
| Author | Rob Tuytel |

### 3.3 Result — verified independently, not taken on trust

| Check | Method | Result |
|---|---|---|
| Download performed | `polyhaven_download_asset` with `confirm_download: true` | `ok: true` |
| Project-root resolution | file landed inside the declared project | **PASS** |
| Containment | `realpath` of file and of parent both resolve inside `assets/external/polyhaven` | **PASS** |
| Size | `ls -l` | 954,257 bytes — exact match |
| Provider MD5 | independent `md5sum` on the downloaded file | `ee99ef89fb50cfeb198db369bb7151f0` — **match** |
| Real image | `file` + magic bytes | `JPEG image data, baseline, 1024x1024`; magic `ffd8ffe0` — **not** an HTML error page |
| Atomic write | stray `.part` scan under `assets/external` | none left behind |
| Manifest append | parsed `polyhaven/manifest.json` | entry **7**, `hash_verified: true`, `import_status: "pending"`, canary `intended_use` recorded |
| Run cap | reported | 954,257 of 262,144,000 bytes used |
| Other assets downloaded | — | **none** |

**Phase 3 verdict: PASS.** Root resolution, containment, provider-hash verification and provenance recording are all confirmed by direct filesystem evidence.

---

## PHASE 4 — GODOT VALIDATION · **PARTIAL (CLI: FAIL · GUI: documented, unexercised)**

### 4.1 CLI investigation — no supported CLI exists here

| Probe | Result |
|---|---|
| `command -v godot godot4` | nothing on PATH |
| `pkg_search godot` in the Linux repo | **no package found** |
| binary scan in prefix `/bin`, `/system/bin`, `/data/local/tmp` | no Godot binary |
| Headless import / script check | **impossible** in this environment |

Conclusion: there is **no supported CLI route** to Godot 4.7.2 on this device. I did not download an unverified third-party binary, and I will not without your explicit instruction.

### 4.2 Evidence the Android Editor is the working path

`.godot/editor/project_metadata.cfg` contains:

```
[editor_metadata]

executable_path="apk"
```

`"apk"` is what Godot reports as its executable path when running from the Android APK — it is written only by the **Godot Android Editor**. Combined with populated `.godot/editor/`, `.godot/imported/` and `uid_cache.bin`, this project has been opened and imported in the Android Editor.

**Caveat:** `dumpsys package` is denied (`missing android.permission.DUMP`, no privileged runner), so I **cannot confirm which Godot version is currently installed**. Version 4.7.2 is asserted by the project brief and by `config/features=PackedStringArray("4.7", "Mobile")`, not by a runtime version string I read.

### 4.3 GUI validation workflow (documented — not yet exercised by me)

1. Open the project in the Godot Android Editor.
2. **Script syntax** — open each `.gd` file; the editor shows parse errors immediately in the script panel. For a whole-project sweep, run the project (Play) and read the **Output** panel and the **Debugger → Errors** tab; a `SCRIPT ERROR` there is a real parse/runtime failure.
3. **Import health** — the FileSystem dock shows imported resources; each asset gains a `.import` sidecar. A red icon means a failed import.
4. **Scene load** — open each scene; a broken `res://` path surfaces as an error rather than silently rendering empty.
5. **Budget check on device** — run on the target phone and watch the Monitor tab (draw calls, video memory, FPS) before any budget claim.

This is the honest ceiling of automated verification right now: **GUI-driven, human-in-the-loop.** It cannot gate CI.

### 4.4 Export templates — PENDING

- `export_presets.cfg` — **absent** (also gitignored by design)
- `export_templates` directories searched to depth 5 across `/storage/emulated/0` — **none found**
- `/storage/emulated/0/Android/data` shows no Godot package (inconclusive — scoped storage hides other apps' data from this UID)

Exporting an APK is therefore **not currently possible**. Templates must be installed through the Android Editor's own template manager before any Android build is attempted.

---

## PHASE 5 — GITHUB SAFETY · **PASS (inspection) · PENDING (remote creation)**

### 5.1 Repository state

- Branch `main`, **zero commits** ("No commits yet on main")
- **No remote configured**
- Everything untracked: `assets/`, `documentation/`, `project.godot`, `reports/`, `tooling/`, `.godot/`(ignored), `.harness/`, `icon.svg`, `icon.svg.import`
- Total working tree **7.2 MB**

### 5.2 Authentication

| Check | Result |
|---|---|
| API identity | `curionex47-spec` (User) |
| Scopes | `repo` present |
| Token file | `~/.gh-token`, mode `0600` |
| Git token rewrite | `url.*.insteadOf` present in `GIT_CONFIG_GLOBAL` |
| Git shell | `/system/bin/sh` executable; helpers work |
| Missing scopes | `workflow`, `read:org`, `gist`, `delete_repo` — non-blocking for a private push |
| Local identity | `user.name=Android Harness`, `user.email=harness@android.local` — cosmetic, should be reset before the first commit |

### 5.3 Secret scan — PASS

Scanned the committable tree for `CLOUDFLARE_API_TOKEN`, `SUPABASE_`, `ghp_`, private-key headers and `password=`. **One match only:** `reports/2026-12-10_MCP_ProjectRoot_Fix.txt:75`, a documentation example containing literal `<secret>` placeholders. **No real credential present.**

### 5.4 Exclusions — 3 gaps in the current `.gitignore`

Already covered: `*.keystore`, `*.jks`, `*.p12`, `*.pem`, `.env`, `export_credentials.cfg`, `export_presets.cfg`, `.godot/`, `*.apk`, `*.aab`, `.gradle/`, `*.log`, `*.tmp`.

**Missing and recommended:**

```gitignore
# Agent runtime scratch — never tracked
.harness/

# Python bytecode from the plugin packaging scripts
__pycache__/
*.pyc

# Third-party archives: provenance lives in manifest.json, archives do not belong in Git
assets/external/**/*.zip
```

The third line matters for licensing, not just size: committing provider archives redistributes them. The manifest already records provider, URL, hash and licence for each.

### 5.5 First-commit plan — prepared, not executed

```bash
cd /storage/emulated/0/documents/HimeshLara_Offline3D_Godot
# 1. apply the three .gitignore additions above
git config user.name  "Himesh"
git config user.email "<your-address>"
# 2. stage and verify before committing
git add -A
git status --short          # confirm no .harness/, no *.zip, no .godot/
# 3. first commit
git commit -m "chore: initial commit — ELARUNE project scaffold, asset connectors, provenance manifests"
# 4. create PRIVATE repo (requires your approval — not executed)
gh repo create ELARUNE-Worldweave --private --source=. --remote=origin --push
```

`--private` is mandatory. Nothing public will be created. Note the free-plan probe reported "no private repos to protect", so the account is on a plan without branch protection — acceptable for a solo project, worth knowing.

### 5.6 Housekeeping before the commit

Both provider manifests contain **duplicate rehearsal entries** — polyhaven ×6 for `yellow_plaster_02` plus the new canary, ambientcg ×5 for `Wood099` — all with `intended_use: "connector integration test"` and `import_status: "pending"`. They are honest history of connector testing, but they will look like six downloads of one texture forever. Recommend a one-time dedupe (keep earliest per asset, append the canary) **before** the first commit, or an explicit note in `documentation/` that these are test records. Your call — I did not touch them.

---

## PHASE 6 — FINAL READINESS AUDIT

| # | Requirement | Status | Evidence |
|---|---|---|---|
| 1.1 | Creative bible inspected | **FAIL** | File absent from device (depth-4 scan) |
| 1.2 | Bible treated as authoritative | **PENDING** | Waiting on upload |
| 1.3 | 11 skills audited for stale refs | **PASS** | 29 SKILL.md lines, exact file:line |
| 1.4 | 7 plugin instructions audited | **PASS** | 11 lines, exact file:line |
| 1.5 | Art-direction proposal prepared | **PASS** | 4 categories, §1.4 |
| 1.6 | Technical/licensing/safeguards preserved | **PASS** | Written no-change list, §1.4 D |
| 1.7 | Source bundles updated | **PENDING** | Zero edits, by your instruction |
| 1.8 | Replacement ZIPs built | **PENDING** | Zero rebuilds |
| 2.1 | 5 project connectors active | **PASS** | All 5 on, all 27 tools answered |
| 2.2 | Redundant globals identified | **PASS** | 4 found, §2.2 |
| 2.3 | Disable recommended, not applied | **PASS** | Nothing disabled |
| 2.4 | Project env configs preserved | **PASS** | Untouched; env vars verified correct |
| 3.1 | Canary selected and presented | **PASS** | `gravel_ground_01` 1K JPG |
| 3.2 | Owner approval obtained before write | **PASS** | Explicit approval received |
| 3.3 | Only the canary downloaded | **PASS** | One call, one file |
| 3.4 | Root resolution verified | **PASS** | File landed in project |
| 3.5 | Containment verified | **PASS** | `realpath` inside provider folder |
| 3.6 | Provider MD5 verified | **PASS** | `ee99ef89…7151f0` independent match |
| 3.7 | Provenance manifest updated | **PASS** | Entry 7, `hash_verified: true` |
| 3.8 | No stray/partial files | **PASS** | No `.part` found |
| 4.1 | Supported Godot CLI available | **FAIL** | No binary, no package in repo |
| 4.2 | GUI validation workflow established | **PASS** (documented) | 5-step flow; **unexercised** |
| 4.3 | Android Editor confirmed as host | **PASS** | `executable_path="apk"` |
| 4.4 | Exact Godot version confirmed at runtime | **PENDING** | `dumpsys` denied; no DUMP permission |
| 4.5 | Export templates present | **FAIL** | None found; no `export_presets.cfg` |
| 4.6 | No unverified binary installed | **PASS** | Nothing installed |
| 5.1 | Repo and auth inspected | **PASS** | `curionex47-spec`, `repo` scope, 0600 token |
| 5.2 | Secrets excluded | **PASS** | Only `<secret>` placeholder in a report |
| 5.3 | `.gitignore` gaps identified | **PASS** | 3 additions specified |
| 5.4 | Private remote plan prepared | **PASS** | Exact commands, §5.5 |
| 5.5 | Remote created / first commit made | **PENDING** | Awaiting approval |
| 5.6 | No public repository created | **PASS** | None created |
| 6.1 | No game content authored | **PASS** | Zero scenes, scripts, resources, terrain, NPCs |
| 6.2 | Production Step 1 not started | **PASS** | Not started |

**Totals: 24 PASS · 4 PENDING · 3 FAIL** (the 3 FAILs are environmental facts, not defects in the work).

---

## CONFIRMATION OF CHANGES

**One write to the project occurred — the canary you approved.** It is listed here in full rather than buried:

1. `assets/external/polyhaven/textures/gravel_ground_01/gravel_ground_01_diff_1k.jpg` — new, 954,257 bytes, CC0.
2. `assets/external/polyhaven/manifest.json` — one append-only entry (7 total).

Nothing else changed:
- No scenes · no scripts · no resources · no project settings · no terrain · no characters · no NPCs
- No plugin installed, enabled, disabled, updated or patched
- No MCP configuration altered · no skills modified
- No bundle source edited · no ZIP rebuilt
- No Godot binary installed · project not opened
- No Git commit · no remote · no repository created
- No Sonniss audio downloaded, uploaded, embedded or analysed

`project.godot` untouched — `config/name="HimeshLara_Offline3D_Godot"` still bearing the old identity, pending your decision.

---

## WHAT NEEDS YOUR APPROVAL

1. **Upload the creative bible** — hard blocker for Phase 1 art direction.
2. **Bundle edit approval** — apply the 40-line change set and rebuild the ZIPs (patch version bump, MCP ids unchanged).
3. **Disable 4 redundant global plugins** — reversible toggle, nothing uninstalled.
4. **GitHub** — create the private repo and make the first commit (`.gitignore` additions applied first).
5. **Manifest dedupe** — clean the 6×/5× rehearsal entries before the first commit, or document them as test records.
6. **`project.godot` identity** — rename `config/name` to ELARUNE, or leave it (renaming has knock-on effects).
7. **Godot version + templates** — tell me where the editor lives and whether to install export templates.

**Production Step 1 has not started and will not start until you explicitly approve it.**
