# Provider Permissions — ELARUNE: THE WORLDWEAVE

**Workstream:** provider authorisation (independent of game production)
**Opened:** 2026-12-11 (local IST) / 2026-12-10 UTC
**Status:** **NO REQUEST HAS BEEN SENT.** No provider communication is authorised yet.

---

## Why this folder exists

Three asset providers restrict automated access in ways their public pages do not fully spell out. Before any new download code is written, we need written permission for the exact operations ELARUNE wants. This folder holds, per provider:

- the exact permission we are asking for,
- the policy evidence that makes asking necessary,
- the date each policy was checked,
- the sendable request draft,
- a permission-aware architecture proposal that stays inactive until permission exists,
- the response status and any reply stored as evidence.

---

## Status at a glance

| Provider | Contact route (verified) | Policy checked | Request prepared | Sent | Response |
|---|---|---|---|---|---|
| **Quaternius** | `laulhet@gmail.com` (site footer) · Discord invite · Twitter @quaternius | 2026-12-11 | **YES** — `quaternius/REQUEST.md` | **NO** | none |
| **Kenney** | Contact form `https://kenney.nl/support#contact` | 2026-12-11 | **YES** — `kenney/REQUEST.md` | **NO** | none |
| **Sonniss** | Contact form `https://sonniss.com/contact/` | 2026-12-11 | **YES** — `sonniss/REQUEST.md` | **NO** | none |

**Nothing has been sent, and nothing may be sent without the owner's explicit go-ahead.**

---

## The fail-closed rule

This workstream is governed by one principle:

> **No permission, no automation.**

- Absent written permission → the connector keeps its current manual handoff. Always.
- Permission granted but the granted scope is narrower than the request → implement **only** the narrower scope.
- Permission ambiguous, expired, or silent on a specific operation → treat that operation as **denied** and record why.
- Permission withdrawn later → the feature is switched off at the next release, not quietly left running.

Every future download tool must consult a permission record before it can run. The design for that gate is in `PERMISSION-GATE.md`.

---

## What is explicitly NOT authorised right now

- No crawler, catalogue scraper or folder enumerator for any provider.
- No bypass of `robots.txt`, authentication, rate limits or download limits.
- No enumeration of the Quaternius Google Drive folder.
- No automated Sonniss bundle download, and no unofficial mirror or third-party torrent.
- No download of any pack, texture or audio file during this stage.
- No claim that a request was sent.

---

## File map

| Path | Purpose |
|---|---|
| `REQUEST-TRACKER.json` | Machine-readable status for all three, including granted scope |
| `PERMISSION-GATE.md` | Fail-closed gate architecture; no code activated |
| `quaternius/REQUEST.md` | Sendable draft |
| `quaternius/ANALYSIS.md` | Policy evidence, permissions matrix, integration proposal, status |
| `kenney/REQUEST.md` | Sendable draft |
| `kenney/ANALYSIS.md` | Policy evidence, permissions matrix, integration proposal, status |
| `sonniss/REQUEST.md` | Sendable draft |
| `sonniss/ANALYSIS.md` | Policy evidence, permissions matrix, integration proposal, status |
| `sonniss/LARGE-FILE-DESIGN.md` | Secure streaming/resumable acquisition + safe extraction design |

---

## How to record a reply

1. Save the provider's reply verbatim beside the request, e.g. `quaternius/REPLY-2026-12-15.md`, with the date it was received.
2. Update `REQUEST-TRACKER.json`: `status`, `granted_scope`, `decided_on`, `evidence_file`.
3. Copy the granted scope into the provider's `ANALYSIS.md` under **Granted scope**, word for word. Do not paraphrase a permission.
4. Only then may implementation begin — and only for the granted operations.

If a reply arrives by Discord or a contact form with no email trail, save a screenshot or the exact quoted text and note the channel. A verbal "go ahead" on a public forum is weaker evidence than an email; record the difference plainly rather than upgrading it.

---

## Existing connectors are unchanged

All seven installed plugin identities and the existing 27 MCP tools remain exactly as they are. This folder adds documentation only. No `server.js` was modified, no ZIP rebuilt, no plugin installed or disabled.
