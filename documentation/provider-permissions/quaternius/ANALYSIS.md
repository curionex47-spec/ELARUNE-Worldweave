# Quaternius — Policy Evidence, Permissions Matrix, Integration Proposal

**Policy checked:** 2026-12-11 (local) / 2026-12-10T21:20Z
**Status:** `not_sent` · **Granted scope:** none · **Implemented:** nothing

---

## 1. What was checked, and what it said

### 1.1 `robots.txt` — no directives

`GET https://quaternius.com/robots.txt` → **HTTP 404**. There is no robots file on the domain, so no crawler exclusions are declared.

**Important:** absence of a robots file is *not* permission to automate. It only means the technical signal is missing. The governing question is the site's terms and the actual delivery mechanism.

### 1.2 The site is GitHub Pages on a custom domain

`https://www.quaternius.com` presents a certificate with `DN: CN=*.github.io` and SANs for `*.github.com`, `*.github.io`, `github.com`. So quaternius.com is served by GitHub Pages — a static site. There is no server-side application to provide an API.

### 1.3 The Download button does not link to a file

Retrieved from the Cube World Kit pack page HTML (2026-12-11):

```js
window.open('https://drive.google.com/drive/folders/1Yyag0ibcOX6lOBY9a3m6iPnz8HwjwLFJ?usp=sharing','_blank');
```

There is **no `.zip` URL anywhere on the page.** The free download is delivered as a **shared Google Drive folder**, opened manually in a new tab.

Consequence: any automation would have to enumerate and fetch from Google Drive. That is (a) not a Quaternius-published download endpoint and (b) subject to Google's own terms on automated access. Both are outside what this project may do without explicit permission.

### 1.4 Licence and tier, per pack

From the same page and the official FAQ:

- Cube World Kit: **CC0**, 108 models, FBX/OBJ/Blend/glTF
- FAQ: each kit's licence is in the details panel **and** as a `.txt` inside the download
- FAQ: packs use **CC0 or the QAL License**; QAL does not allow direct reselling
- FAQ: commercial, educational and personal use permitted; attribution not required; modification allowed
- The page offers **Source kits** via Patreon tiers (Silver $10 / Gold $20 / Diamond $50 claim credits, redeemed through Discord). These are **paid entitlements** and out of scope entirely.

---

## 2. The nine permissions we need

| # | Permission | Current answer | Can we proceed? |
|---|---|---|---|
| 1 | Catalogue discovery / API access | No API; static site. Pack pages are public HTML. | **Pending** — need explicit "yes, read pack pages" |
| 2 | Official direct-download or approved Drive access | No direct URL; Drive folder only | **Blocked** until answered |
| 3 | Per-pack licence + tier verification | Stated on page and in licence .txt | **Yes** — reading a page the owner opened is not crawling |
| 4 | Owner-operated automated download | Unknown | **Pending** |
| 5 | Rate limits / concurrency | Unknown | **Pending** |
| 6 | Local caching for this project | Nothing in terms prohibits private local copies | **Pending confirmation** |
| 7 | Safe extraction + import | Not addressed by provider; our own safety rules apply | **Yes** — local operation, no provider contact |
| 8 | Attribution | Not required (FAQ) | **Yes** — we will credit anyway |
| 9 | Ongoing vs per-pack permission | Unknown | **Pending** |

**Effective position:** items 3, 7 and 8 are already satisfied by public statements. Items 1, 2, 4, 5, 6 and 9 require a written answer. Until then the connector performs **no network requests at all**.

---

## 3. Integration proposal — dormant until granted

Three possible outcomes, each with a distinct implementation. None is active.

### Outcome A — direct per-pack file URL granted (best case)

```
quaternius_download_pack(pack_page_url, expected_licence, tier_confirmation,
                         confirm_download: true, destination,
                         owner_confirmed_licence: true,
                         owner_confirmed_free_tier: true)
```

- Accepts only a `https://quaternius.com/...` page URL the owner opened.
- Resolves the download link **from that one page**, never across the site.
- Host allow-list: `quaternius.com` + whatever host the resolved link names, with a manual redirect check on every hop.
- Requires all four existing confirmations plus an exact expected size or hash when the provider publishes one.
- Writes `.part` → rename, realpath containment, manifest append.

### Outcome B — Drive folder is the only route (likely)

**Do not automate retrieval.** Keep the manual handoff. Optionally add a *local* enhancement that requires no network: after the owner drops the downloaded archive into `assets/external/quaternius/<pack>/`, a `quaternius_record_manual_import` call already computes file count, bytes and licence-file SHA-256. That is the correct end state.

### Outcome C — permission granted but narrow (e.g. rate-limited or per-pack approval only)

Implement exactly the granted subset. If they cap it at, say, one pack per week, the tool must enforce that bound itself and refuse beyond it.

### Fail-closed default

If the tracker shows `status != granted` for `automated_download`, the tool refuses with a message naming the tracker file and the missing permission — it must not silently fall back to a manual-looking success.

---

## 4. What will not be built, regardless

- A catalogue crawler of any kind.
- Google Drive folder enumeration, even if the folder is public.
- Any access to Source kits or Patreon/Discord entitlements.
- A scraper that walks pack pages to build a local index.

---

## 5. Response status

| Field | Value |
|---|---|
| Sent on | — |
| Reply received | none |
| Granted scope | none |
| Evidence file | none |
| Next action | owner decides whether to send |
