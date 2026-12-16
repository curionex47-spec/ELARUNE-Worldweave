# ELARUNE: THE WORLDWEAVE — Provider Permission Packages

**Report date:** 2026-12-11 (local IST) / 2026-12-10T21:45Z
**Agent:** DeepSeek V4.1 Flash 1017
**Workstream:** provider authorisation — independent of game production
**Status:** Three packages prepared. **Nothing sent. Nothing downloaded. No network code written.**

---

## 1. What this stage produced

A complete, reviewable permission dossier under `documentation/provider-permissions/` — ten files, one per provider plus shared governance:

| File | Purpose |
|---|---|
| `README.md` | Index, status table, fail-closed rule, how to record a reply |
| `REQUEST-TRACKER.json` | Machine-readable register — all three `not_sent`, empty scopes |
| `PERMISSION-GATE.md` | Fail-closed gate architecture; no code activated |
| `quaternius/REQUEST.md` | Sendable draft (email) |
| `quaternius/ANALYSIS.md` | Policy evidence, 9-permission matrix, integration proposal, status |
| `kenney/REQUEST.md` | Sendable draft (web form) |
| `kenney/ANALYSIS.md` | Same structure |
| `sonniss/REQUEST.md` | Sendable draft (web form) |
| `sonniss/ANALYSIS.md` | Same structure |
| `sonniss/LARGE-FILE-DESIGN.md` | Secure resumable acquisition + safe extraction specification |

---

## 2. Contact routes — verified live, not assumed

| Provider | Route | How it was verified |
|---|---|---|
| **Quaternius** | `laulhet@gmail.com` | Extracted from the footer of the official pack page HTML. Alternates: Discord invite linked from the site, Twitter `@quaternius`. |
| **Kenney** | `https://kenney.nl/support#contact` | Form action read from the page source: `POST https://kenney.nl/support#contact`. |
| **Sonniss** | `https://sonniss.com/contact/` | Contact page exists. The published email is **Cloudflare-obfuscated** on every page (`/cdn-cgi/l/email-protection`), so it is **not guessed or reconstructed** — the form is the route. |

---

## 3. Policy evidence — checked 2026-12-11

### Quaternius

- `robots.txt` → **HTTP 404**; no directives. Absence is *not* permission.
- Site is **GitHub Pages** on a custom domain (`CN=*.github.io` certificate) — a static site with no API surface.
- **The decisive finding:** the Download button does not link to a file. It runs
  `window.open('https://drive.google.com/drive/folders/1Yyag0ibcOX6lOBY9a3m6iPnz8HwjwLFJ?usp=sharing')` — a **shared Drive folder**. There is no `.zip` URL on the page.
- FAQ: per-pack licence in the details panel *and* a `.txt` inside the download; packs are CC0 or QAL; commercial use allowed; attribution not required. Source kits are a **paid Patreon/Discord entitlement**.

### Kenney

- `robots.txt` confirmed unchanged: `Disallow: /assets/`, `/downloads/`, `/files/` for all agents, with only a named `redditbot` exemption. AI crawlers fully disallowed.
- `kenney.nl/support` confirms CC0, commercial use, **attribution not required**, and that the All-in-1 bundle is paid.
- No API, feed or developer endpoint exists.

### Sonniss

- **ToS v2.0** (effective 2026-09-06), verbatim: *"We reserve our rights, including the database right in our catalogue, against text and data mining, and we make that reservation expressly for the purposes of **Article 4(3) of Directive (EU) 2019/790**."*
- Same document: *"…link sharing, **bulk harvesting or automated access** — we may look into it, and suspend access while we do."*
- **EULA v2.0** (effective 2026-08-27) retrieved in full: unlimited projects for life, commercial use, no attribution, modification allowed, **seeding official torrents permitted**, synchronisation in games allowed; prohibits supplying effects *as sound effects*, standalone redistribution, and **AI training/development/enhancement**.
- **The trap worth flagging:** `sonniss.com/robots.txt` does **not** disallow general crawling — it only blocks faceted query paths. A naive checker would read that as a green light. The **ToS is the binding restriction**, and it explicitly reserves TDM. This is exactly the "publicly indexed ≠ permission" case.

---

## 4. The nine permissions, answered per provider

| # | Permission needed | Quaternius | Kenney | Sonniss |
|---|---|---|---|---|
| 1 | Catalogue discovery / API | Pending | **No** | **No** |
| 2 | Official direct-download | Blocked (Drive only) | **No** | Blocked |
| 3 | Licence + tier verification | **Yes** | **Yes** | **Yes** |
| 4 | Owner-operated automated download | Pending | Blocked | Blocked |
| 5 | Rate limits / concurrency | Pending | N/A | Pending |
| 6 | Local caching for this project | Pending | **Yes** | **Yes** |
| 7 | Safe extraction + import | **Yes** (local) | **Yes** (local) | **Yes** (local) |
| 8 | Attribution | **Yes** (not required; we credit) | **Yes** (not required; we credit) | **Yes** (not required; we credit) |
| 9 | Ongoing vs per-item | Pending | Pending | Pending |

Items 3, 7 and 8 are already satisfied by public statements. Items 1, 2, 4, 5, 6, 9 need written answers.

---

## 5. Architecture proposals — written, dormant

Each provider has a three-outcome proposal; none is active.

- **Quaternius:** (A) if a direct per-pack URL is granted, a `quaternius_download_pack` that resolves the link from the *one page the owner opened*, with four confirmations and host allow-listing; (B) if Drive is the only route — **do not automate**; (C) explain a narrower grant is implemented exactly.
- **Kenney:** the current manual handoff is already the compliant maximum. If an API is ever offered, a search/details/download chain with HTML-response rejection and All-in-1 refusal. If nothing is offered, add a note to the skill so a future agent does not "helpfully" add a scraper.
- **Sonniss:** a `sonniss_download_part` gated on permission, one part at a time; and the local-only `sonniss_extract_part` which needs no provider grant at all.

---

## 6. Sonniss large-file subsystem — designed, not built

`sonniss/LARGE-FILE-DESIGN.md` specifies a seven-state machine (PREFLIGHT → HEAD → STREAMING → PAUSED → VERIFYING → COMPLETE/QUARANTINED), with:

- **preflight** free-space check (`content-length × 1.2`), Wi-Fi-only default, battery floor, one-part-at-a-time
- **streaming** to disk with 8 MiB `fsync`, bounded retries (3, exponential), immediate stop on rate-limit
- **resumption** via `Range` — and the important guard that if the server answers `200` instead of `206`, the file is **truncated and restarted**, never appended
- **four independent integrity checks:** exact size, `PK` signature, ZIP central-directory parse, SHA-256 (recorded as provenance, **never** called provider-verified)
- **safe extraction:** zip-slip realpath containment, absolute-path rejection, symlink refusal, 20,000-entry cap, 4 GiB / 40:1 decompression-bomb cap, duplicate-name refusal, dry-run before writing, atomic move
- **caps unchanged.** The proposal is not "raise the limit" but "change its shape": a provider-scoped override keyed to the exact official URL pattern, unreachable from any other provider. A global number going up is how a guard stops being a guard.

---

## 7. The gate

`PERMISSION-GATE.md` defines `allow(provider, operation)` with seven checks, ending in `ALLOW "granted:<date>"`. Anything unknown — unreadable tracker, missing provider, non-granted status, operation not in scope, **grant without a stored evidence file**, undated grant — resolves to **DENY**.

Refusals return structured reasons (`permission_required`, `status: not_sent`, tracker path, and the manual handoff), so a blocked call never looks like a network error and never quietly degrades into "I'll pretend it worked".

---

## 8. What was NOT done — explicitly

- **No request sent.** No email, no web form, no Discord message. All three drafts sit in `REQUEST.md` files awaiting your go-ahead.
- **No download.** No pack, texture, audio or archive was fetched. Asset tree unchanged; all five manifests unchanged.
- **No network code written or activated.** Every `server.js` is byte-identical to the committed baseline.
- **No crawler, no Drive enumeration, no robots bypass, no mirror, no torrent.**
- **No AI processing of audio** — none was obtained, and none will be.
- **No plugin installed, disabled or rebuilt.** All seven installed identities and their 27 tools are exactly as committed.
- **Production Step 1 not started.**

Git state: only `documentation/provider-permissions/` is new. The three pending `reports/` paths are the previous rotation, still uncommitted by design.

---

## 9. What needs you

1. **Read the three `REQUEST.md` drafts** and decide whether to send them — and from which address. You send; I do not.
2. **Kenney and Sonniss use web forms**, so the text must be pasted by you; I cannot submit forms.
3. **Quaternius is an email**, so it can be sent from your own mail client with your signature.
4. When a reply arrives, save it verbatim beside the request and update the tracker. Then, and only then, implementation begins — limited strictly to the granted scope.
