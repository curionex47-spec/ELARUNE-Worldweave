# ELARUNE: THE WORLDWEAVE — Private Baseline Backup & Provider Automation Audit

**Report date:** 2026-12-11 (local) · 2026-12-10T21:xxZ
**Agent:** DeepSeek V4.1 Flash 1017
**Project:** `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot`
**Engine:** Godot 4.7.2 · Git 2.56.0 · gh 2.102.0

**Overall:** **Part A COMPLETE and verified.** **Part B: all three automation candidates BLOCKED by provider rules; one design proposal (Openverse) prepared, not built.** Zero downloaders implemented — because none of the three is permitted.

---

# PART A — PRIVATE BASELINE BACKUP · PASS

## A.1 State re-inspected immediately before commit

Nothing was assumed from the previous report.

| Check | Result |
|---|---|
| Project root | `/storage/emulated/0/documents/HimeshLara_Offline3D_Godot` |
| Branch | `main` |
| Commits before | 0 |
| Remotes before | none |
| Staged | 92 files, 0 unstaged |
| Local identity | `curionex47-spec` / `365341371+curionex47-spec@users.noreply.github.com` |

## A.2 Safety checks re-run immediately before commit

| Requirement | Result |
|---|---|
| No API keys / tokens / passwords / private keys | **PASS** — none staged |
| No signing credentials | **PASS** — no keystore/jks/p12/pem |
| No `.godot` cache | **PASS** — 0 |
| No `.harness` scratch or logs | **PASS** — 0 |
| No `__pycache__` / `*.pyc` | **PASS** — 0 |
| No `assets/external/**/*.zip` provider archives | **PASS** — 0 |
| No APK / AAB / `export_presets.cfg` / `export_credentials.cfg` | **PASS** — 0 |
| All 7 rebuilt plugin ZIPs present | **PASS** — 7/7 |
| Source bundles present | **PASS** — 7 `plugin.json`, 5 `server.js`, 11 `SKILL.md` |
| Creative bible present | **PASS** — `docs/design/…CREATIVE_BIBLE_V2.txt` |
| 5 provenance manifests present | **PASS** — polyhaven, ambientcg, kenney, quaternius, sonniss |

> One check initially reported a false failure: I used `grep -qc`, which returns an exit status and no output, so the capture was empty. Re-verified explicitly — the bible is staged. The test was wrong, not the file.

`.gitignore` corrected rules preserved verbatim: `.harness/`, `__pycache__/`, `*.pyc`, `assets/external/**/*.zip`. No manifest record was deduplicated or deleted — all append-only history intact (polyhaven 7 entries, ambientCG 5).

## A.3 Commit created

| Field | Value |
|---|---|
| Hash | `38d8ac8d3957ba62da58d9f650934c7757f66174` |
| Tree | `673909d7bfc43a4b22b5e5ea5b457e2a68ff9600` |
| Author | `curionex47-spec <365341371+curionex47-spec@users.noreply.github.com>` |
| Files | 92 |
| Message | the reviewed initial-baseline message |

Repository-local identity only. Global Git configuration untouched.

## A.4 Private repository created and pushed

`gh repo create --source=.` failed with *"current directory is not a git repository"* even though `git rev-parse --git-dir` resolved correctly from the same shell. Rather than debug the harness mount, I used the equivalent, better-audited two-step path:

1. `gh repo create ELARUNE-Worldweave --private` → created empty private repo
2. **Verified `isPrivate: true` before any push**
3. `git remote add origin …`
4. `git push -u origin main`

| Verification | Result |
|---|---|
| URL | `https://github.com/curionex47-spec/ELARUNE-Worldweave` |
| Visibility | **PRIVATE** (`isPrivate: true`) — confirmed *before* and after push |
| Local HEAD | `38d8ac8d3957ba62da58d9f650934c7757f66174` |
| Remote `origin/main` | `38d8ac8d3957ba62da58d9f650934c7757f66174` |
| Match | **identical** |
| Upstream | `origin/main` set |
| Ahead / behind | `0 / 0` |
| Working tree | **clean** (0 changes) |

No public repository was created at any point.

*(A test artifact `test-results-hardening.json` was modified by the Part B test run and restored with `git checkout --`; the tree is clean.)*

---

# PART B — PROVIDER AUTOMATION AUDIT

## Decision matrix

| Provider | Automation permitted? | Decisive evidence | Action taken |
|---|---|---|---|
| **Poly Haven** | **YES** (already live) | Official `api.polyhaven.com` | Unchanged — real downloader already exists |
| **ambientCG** | **YES** (already live) | Official `ambientCG.com/api/v3` | Unchanged — real downloader already exists |
| **Quaternius** | **NO** | Download = Google Drive folder; no direct URL | **BLOCKED** + permission draft |
| **Kenney** | **NO** | robots.txt disallows `/assets/`, `/downloads/`, `/files/` | **BLOCKED** + permission draft |
| **Sonniss** | **NO** | ToS v2.0 express Art. 4(3) TDM reservation | **BLOCKED** + permission draft |
| **Openverse** | Unknown, separate | API live and documented | **PROPOSED ONLY** — not built |

## Provider 1 — Quaternius · **BLOCKED**

**Live findings (retrieved this session):**

- `https://quaternius.com/robots.txt` → **HTTP 404**. No robots exclusions are declared.
- `www.quaternius.com` presents a `*.github.io` certificate — the site is **GitHub Pages** on a custom domain.
- The Cube World Kit pack page confirms licence **CC0** and 108 models in FBX/OBJ/Blend/glTF.
- **The decisive fact:** the Download button does not link to a file. The page HTML contains:

```js
window.open('https://drive.google.com/drive/folders/1Yyag0ibcOX6lOBY9a3m6iPnz8HwjwLFJ?usp=sharing','_blank')
```

It opens a **shared Google Drive folder**. There is no provider-published direct archive URL anywhere on the page.

**Conclusion:** automating this would mean enumerating and fetching from a Google Drive folder — scraping a third-party service whose own terms restrict automated access, and which is not a Quaternius-published download endpoint. That is precisely what the brief forbids (§4: a publicly indexed page is not permission to download automatically). The FAQ confirms per-pack CC0/QAL and that **Source kits are a paid Patreon/Discord tier** — a separate entitlement I must not touch.

**No `quaternius_download_pack` tool was implemented.** Existing honest handoff and per-pack licence gate remain unchanged.

## Provider 2 — Kenney · **BLOCKED**

**Live `kenney.nl/robots.txt` (confirmed this session):**

```
User-agent: GPTBot / ChatGPT-User / OAI-SearchBot / ClaudeBot /
Claude-User / Google-Extended / CCBot / Bytespider / PerplexityBot
Disallow: /

User-agent: ×
Disallow: /assets/
Disallow: /downloads/
Disallow: /files/

User-agent: redditbot
Allow: /assets/
Allow: /media/
Disallow: /downloads/
Disallow: /files/
```

The restriction is current, unambiguous, and applies to every agent except a named allowlist (redditbot). It has not relaxed since the connector was written.

**Conclusion:** no catalogue search and no automated download is permitted. The connector's existing behaviour — catalogue URL plus manual handoff — is **already correct**, not merely a convenience. No change made. The paid All-in-1 bundle remains excluded.

## Provider 3 — Sonniss GDC 2026 · **BLOCKED**

**Live `sonniss.com/terms/` — Terms of Service v2.0, effective 6 September 2026. Exact wording retrieved:**

> *"We reserve our rights, including the database right in our catalogue, against text and data mining, and we make that reservation expressly for the purposes of **Article 4(3) of Directive (EU) 2019/790** and anything equivalent to it."*

> *"We keep a record of downloads on every order. If we see something that looks like link sharing, **bulk harvesting or automated access**, we may look into it, and suspend access while we do."*

This is an **express, machine-readable-intent TDM opt-out** — stronger than a robots directive because it names the statutory provision. The five public part URLs and the official torrent being published does **not** grant a right to script unattended transfers; the ToS explicitly watches for exactly that pattern.

**Conclusion:** no crawler, no automated downloader, no unattended torrent client. Existing local recording/verification tools stay. Post-download automation was left as-is this pass (see B.5).

## Provider 4 — Openverse · **PROPOSED ONLY, NOT BUILT**

**Live API verification (mocked-free, metadata only, no audio downloaded):**

```
GET https://api.openverse.org/v1/audio/?q=wind&page_size=2   → 200
x-ratelimit-limit-anon_burst:     100/min
x-ratelimit-limit-anon_sustained: 1000/day
result_count: 240
```

Each result carries `id`, `title`, `creator`, `creator_url`, `license`, `license_version`, `license_url`, `attribution`, `provider`, `source`, `foreign_landing_url`, `url`, `filesize`, `filetype`, `alt_files`.

**Two findings that change the design:**

1. **Both sample results were `by-nc`** — CC BY-NC 3.0 and 4.0. Non-commercial. For ELARUNE this is a hard reject, so the licence filter is a *primary* control, not a nicety.
2. **`url` is a low-quality preview MP3** (`cdn.freesound.org/previews/…-hq.mp3`), while full WAVs sit behind `alt_files` → `freesound.org/apiv2/sounds/…/download/`, which requires **the source provider's own API token**. Openverse gives you metadata and a preview; it does not hand you the master file.

**Design summary for a future `himesh-openverse-audio` connector (not built):**

- documented API only; never scrape; honour 100/min and 1000/day; cache and back off
- query narrowly, paginate deliberately, never enumerate the catalogue
- filter to licences permitting commercial use **and** modification; reject `by-nc`, `by-nd`, `by-nc-nd`
- resolve `foreign_landing_url` and re-verify the item licence at source before download
- store creator, title, source page, source URL, licence, licence URL, attribution text, filetype, size, SHA-256, acquisition date
- one owner-approved sound per `confirm_download: true`; never bulk
- display required Openverse attribution and honour the source licence attribution
- never send audio to any AI service

**Fee/access implications that need your decision before build:** anonymous rate limits are modest; heavy or commercial use may require an API key and Openverse reserves the right to charge for commercial/heavy API usage. Several sources will need their own accounts/tokens for master files. I could not retrieve the current terms URL (`/terms` and `/terms-of-service` both 404), so the exact current wording is **PENDING** — I have not invented it.

Openverse is an **alternative source**, not a Sonniss replacement. Nothing here is labelled as Sonniss audio.

---

# TESTS

| Suite | Type | Result |
|---|---|---|
| `test-hardening.js` | mocked/sandboxed | **39 passed, 0 failed, 0 blocked** |
| Live downloads | none | **not performed** |
| New downloader tests | n/a | no downloader implemented |

The hardening suite exercised the controls the brief lists — rejected hosts, redirect validation, symlink-escape rejection, path containment, collision-safe writes, corrupt-manifest preservation, 8-way manifest concurrency, no leftover `.part` files, project-root discovery and JSON-RPC error handling. It also confirms the **27 tools still work after the Phase 1 identity edits**.

---

# ZIPS — NONE REBUILT

No production code changed in this pass, so no ZIP was rebuilt and no version was bumped. All seven remain exactly as verified in Phase 1:

| ZIP | Version | SHA-256 (first 16) |
|---|---|---|
| himesh-polyhaven-assets.zip | 1.1.1 | `9caeeae2395d73b3` |
| himesh-ambientcg-assets.zip | 1.1.1 | `d87f53434b994d03` |
| himesh-kenney-assets.zip | 1.1.1 | `601b5837a46642de` |
| himesh-quaternius-assets.zip | 1.0.1 | `6fd7411632dacf17` |
| himesh-sonniss-audio.zip | 1.0.1 | `4d2f32ad20da6342` |
| himesh-asset-library-skills.zip | 1.0.1 | `8266057a6e82bcdb` |
| himesh-external-asset-skills.zip | 1.0.1 | `59991f95648dd691` |

---

# B.5 WHY NO SONNISS POST-DOWNLOAD EXTRACTION TOOL THIS PASS

The brief permits improving post-download automation (verify a local ZIP, extract safely, inventory, record). I deliberately did **not** ship it.

Node has no built-in unzip. A correct implementation needs central-directory parsing, deflate handling, ZIP-slip and absolute-path rejection, symlink checks, entry-count and uncompressed-size caps, duplicate-name collision policy, CRC verification and atomic writes. Shipping that into a connector that writes files, without a dedicated test pass for each of those cases, is exactly the kind of rushed change that produces a path-traversal bug.

**Recommendation:** give it its own review cycle with the full mocked test matrix, as version 1.0.2. Say the word and it becomes the next task.

---

# PERMISSION REQUESTS — DRAFTS, NOT SENT

## To Quaternius

> Hello — I maintain an offline Godot project that uses your free packs (e.g. Cube World Kit, CC0). Your Download button currently opens a shared Google Drive folder. May I ask whether you would permit a scripted, owner-authorised client to fetch a single named pack archive at a time from an official direct link, if you were to expose one? No catalogue crawling, no mirroring, no redistribution, one pack per explicit confirmation. If not, I will continue with manual downloads — thank you for keeping these packs free.

## To Kenney

> Hello — your robots.txt disallows `/assets/`, `/downloads/` and `/files/` for automated agents, and I am honouring that. Before I close the question for good: is there any officially supported automated access route for free packs — a feed, an API, or a documented direct-download pattern — that you would be happy for an owner-authorised client to use one pack at a time? If the answer is no, that is completely fine and I will keep the manual workflow.

## To Sonniss

> Hello — I would like to confirm something rather than assume it. Your Terms of Service v2.0 reserve text and data mining under Art. 4(3) of Directive (EU) 2019/790, which I respect and am not circumventing. For the free #GameAudioGDC 2026 bundle only: would Sonniss permit an owner-authorised client to automatically download **only** the five published ZIP parts from their official direct URLs (or the official torrent), with no catalogue scraping, no mirroring, no sharing, strict per-part limits and a recorded licence? If not, I will continue downloading manually. Thank you.

**None of these has been sent.**

---

# WHAT CHANGED IN THE REPOSITORY

- The committed baseline (`38d8ac8`, 92 files) — unchanged since the push
- This report added to `reports/`
- Nothing else. No plugin, manifest, asset, project setting or game file touched.

The report rotation produces exactly three pending Git paths, by design:

```
 D  reports/(latest) 2026-12-11_ELARUNE_GitHub_Baseline.md      (renamed away, prefix removed)
??  reports/2026-12-11_ELARUNE_GitHub_Baseline.md               (the archived copy)
??  reports/(latest) 2026-12-11_ELARUNE_Private_Backup_and_Provider_Audit.md   (this report)
```

The new report is **intentionally left uncommitted** — committing it would be a second, unapproved push. The working tree was fully clean at the moment the baseline commit was verified; these three entries appeared afterwards, purely from report rotation. One follow-up commit can settle them whenever you approve.

---

# NEXT OWNER APPROVALS

1. **Send the three permission requests?** Drafts above are ready.
2. **Build the Openverse connector?** Needs your decision on API key, rate-limit tier and potential commercial-use fees.
3. **Build the Sonniss safe-extract tool** as the next reviewed pass (v1.0.2)?
4. **Commit this report** as a follow-up commit?

Production Step 1 remains **NOT STARTED**. No scenes, scripts, resources, terrain, characters or gameplay were created. `project.godot` untouched.
