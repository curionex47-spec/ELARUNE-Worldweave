# Kenney — Policy Evidence, Permissions Matrix, Integration Proposal

**Policy checked:** 2026-12-11 (local) / 2026-12-10T21:20Z
**Status:** `not_sent` · **Granted scope:** none · **Implemented:** nothing

---

## 1. What was checked, and what it said

### 1.1 `robots.txt` — unambiguous, still in force

`GET https://kenney.nl/robots.txt` (retrieved 2026-12-11):

```
User-agent: GPTBot / ChatGPT-User / OAI-SearchBot / ClaudeBot /
Claude-User / Google-Extended / CCBot / Bytespider / PerplexityBot
Disallow: /

User-agent: *
Disallow: /assets/
Disallow: /downloads/
Disallow: /files/

User-agent: redditbot
Allow: /assets/
Allow: /media/
Disallow: /downloads/
Disallow: /files/
```

The general agent rule disallows the three paths that matter: the catalogue (`/assets/`), the download endpoint (`/downloads/`) and file delivery (`/files/`). Only a named allowlist (redditbot) is exempted. Nothing has relaxed.

### 1.2 Licence and attribution — clear and permissive

From `https://kenney.nl/support` (retrieved 2026-12-11):

- "all game assets on the asset pages are public domain licensed (**CC0**)" and free for commercial use
- "**Attribution is not required.** If you want to support us mention 'Kenney' or use one of the badges."
- "Refrain from using the 'Kenney' logo seen on top of the page separately."
- The paid **All-in-1** bundle is a paid product and is not in scope.

### 1.3 No documented API

No API, feed or developer endpoint is advertised on the support page or linked from the catalogue. Distribution runs through the site and through Itch.io / Steam / Epic for purchased products ("You can recover lost downloads or purchases through Itch.io support, Steam support or Epic Games Store support").

---

## 2. The nine permissions we need

| # | Permission | Current answer | Can we proceed? |
|---|---|---|---|
| 1 | Catalogue discovery / API access | **Disallowed** by robots (`/assets/`) | **No** |
| 2 | Official direct-download or approved access | **Disallowed** by robots (`/downloads/`, `/files/`) | **No** |
| 3 | Per-pack licence + tier verification | Owner reads the page; CC0 confirmed publicly | **Yes** — human review is not crawling |
| 4 | Owner-operated automated download | Unknown; robots says no | **Blocked** |
| 5 | Rate limits / concurrency | N/A while disallowed | **Blocked** |
| 6 | Local caching for this project | CC0 permits private use | **Yes** for hand-downloaded files |
| 7 | Safe extraction + import | Local operation, our own rules | **Yes** |
| 8 | Attribution | Not required; we will credit anyway | **Yes** |
| 9 | Ongoing vs per-pack permission | Unknown | **Pending** |

**Effective position:** the connector's existing behaviour — catalogue URL plus manual handoff, no requests to kenney.nl — is **already the compliant maximum**. The request to Kenney is therefore not groundwork for a downloader we intend to build; it is a genuine enquiry into whether a supported route exists that we have missed.

---

## 3. Integration proposal — dormant until granted

### Current state (keep)

`kenney_search_packs` returns the official catalogue URL and a four-step handoff. It makes **no request to kenney.nl**. That is the correct fail-closed behaviour and needs no change.

### If Kenney grants nothing (most likely)

No change. Optionally: document in the skill that the manual step is a *permission* constraint, not laziness, so a future agent does not "helpfully" add a scraper.

### If Kenney offers an official API or feed

```
kenney_search_packs(query, category)      → official API only
kenney_get_pack_details(page_url)         → official metadata
kenney_download_pack(download_url, pack_name, licence,
                     owner_confirmed_free: true,
                     price_confirmation, confirm_download: true)
```

Constraints that would apply regardless of grant:

- host allow-list `kenney.nl` / `www.kenney.nl` only; every redirect re-validated
- HTML responses rejected (a login or error page must never be saved as a pack)
- the paid All-in-1 bundle refused by name and by URL
- one pack per explicit confirmation; no queue, no "download all"
- `.part` then atomic rename; 100 MiB per-file cap unchanged

### If permission is granted but narrow

Implement only the narrow scope. If they allow one pack per day, the tool enforces that and refuses beyond it rather than ignoring the bound.

---

## 4. What will not be built, regardless

- Any request to `/assets/`, `/downloads/` or `/files/`.
- Any attempt to defeat the robots rule via a different user-agent, a proxy, a third-party mirror or a cached copy.
- Any use of the paid All-in-1 bundle.

---

## 5. Response status

| Field | Value |
|---|---|
| Sent on | — |
| Reply received | none |
| Granted scope | none |
| Evidence file | none |
| Next action | owner decides whether to send |
