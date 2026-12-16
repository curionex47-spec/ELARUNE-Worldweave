# Permission Gate — Fail-Closed Architecture

**Status:** DESIGN ONLY — NO CODE ACTIVATED · **Prepared:** 2026-12-11
**Applies to:** Quaternius, Kenney, Sonniss (Poly Haven and ambientCG already hold public API rights and are not gated by this file)

---

## 1. Principle

> A permission that cannot be *proven at runtime* is treated as absent.

The gate exists so that a future agent — or a future version of me — cannot "helpfully" add a downloader and have it silently work. Code may exist; the gate decides whether it may open a socket.

Crucially, the gate is **fail-closed**: the default branch is refusal. Every unknown, every parse error, every expired record, every missing field resolves to *no*.

---

## 2. The record

One machine-readable file, already created: `REQUEST-TRACKER.json`.

Per provider it carries `status`, `granted_scope[]`, `decided_on`, `evidence_file`. The gate reads only `granted_scope` — **a request being prepared, sent, or "probably fine" is not a grant.**

### Status vocabulary

| Status | Meaning | Gate behaviour |
|---|---|---|
| `not_sent` | Draft exists, nothing sent | **Deny** |
| `pending` | Sent, awaiting reply | **Deny** |
| `granted` | Written permission received | Allow **only** listed scope |
| `partially_granted` | Narrower than requested | Allow only the narrower scope |
| `denied` | Refused | **Deny** permanently; remove the code path at next release |
| `expired` | Grant had a term that lapsed | **Deny** |
| `withdrawn` | Provider revoked it | **Deny**; disable feature at next release |
| `unknown` / unreadable / absent | Anything else | **Deny** |

### Scope tokens

Operations are named, never inferred:

```
catalogue_api            official documented API access
catalogue_read_public    read public pages a human could open
direct_download          fetch a single named asset from an official URL
automated_download       owner-operated unattended transfer
resumable_transfer       HTTP Range resumption
local_cache              keep archives locally for this project
safe_extract             unpack a local archive after confirmation
import_to_godot          move files into the project
```

A tool asks for a token, not for a vibe. `automated_download` without `direct_download` is meaningless and is rejected as an inconsistent record.

---

## 3. The decision function

```
allow(provider, operation) -> {allowed: bool, reason: str}

1. read tracker           -> unreadable?            DENY "tracker_unreadable"
2. find provider          -> absent?                DENY "provider_not_registered"
3. status                 -> not granted/partial?   DENY "status:<status>"
4. operation in scope?    -> no?                    DENY "not_in_granted_scope"
5. evidence_file exists?  -> no?                    DENY "grant_without_evidence"
6. decided_on valid date? -> no?                    DENY "grant_undated"
7. otherwise                                        ALLOW  "granted:<date>"
```

Step 5 matters: a scope entry without a stored reply is a rumour, and rumours do not open sockets.

---

## 4. Where the gate plugs in

| Tool (not yet built) | Required token | Fails to |
|---|---|---|
| `quaternius_download_pack` | `automated_download` + `direct_download` | refuse with tracker path |
| `quaternius_search_packs` (catalogue read) | `catalogue_read_public` | return handoff instead |
| `kenney_search_packs` (catalogue read) | `catalogue_read_public` | return handoff instead |
| `kenney_download_pack` | `automated_download` + `direct_download` | refuse |
| `sonniss_download_part` | `automated_download` + `resumable_transfer` | refuse |
| `sonniss_extract_part` | `safe_extract` (**local only**) | refuse unless a recorded part exists |

`sonniss_extract_part` is the one candidate that touches no network and therefore needs no provider grant — only the owner's `confirm_extract: true` and an existing recorded archive. It is the safest first implementation when the time comes.

---

## 5. Refusal must be visible, not silent

A denied call returns a structured, honest error:

```json
{
  "ok": false,
  "refused": true,
  "reason": "permission_required",
  "provider": "kenney",
  "operation": "automated_download",
  "tracker": "documentation/provider-permissions/REQUEST-TRACKER.json",
  "status": "not_sent",
  "explain": "Kenney robots.txt disallows /downloads/ and /files/. No written permission is on file. Use the manual handoff: open https://kenney.nl/assets and supply the official link."
}
```

The failure must **not** look like a network error, and must never degrade into "download it manually and I'll pretend" — the handoff is a different, explicit path.

---

## 6. Review duties

- Any change to a `granted_scope` requires the reply text saved as evidence **first**.
- A grant with an expiry date must set `decided_on` and be re-checked after that date; the gate denies automatically once expired rather than waiting for someone to notice.
- Providers can change terms. Policy is re-checked at the start of any workstream that touches a provider, and the date recorded here — not remembered from a previous conversation.

---

## 7. Current truth

All three providers stand at `not_sent` with empty `granted_scope`. Therefore, today, the gate denies every automated operation for Quaternius, Kenney and Sonniss. That is the intended state, and the correct one.
