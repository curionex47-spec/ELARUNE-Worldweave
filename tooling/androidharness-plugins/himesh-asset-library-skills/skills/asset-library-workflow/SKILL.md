---
name: asset-library-workflow
description: >
  Orchestrate third-party asset acquisition for the ELARUNE: THE WORLDWEAVE Godot project end to end: choose
  the right provider, search, shortlist, read metadata, get owner approval, download with
  confirmation, verify integrity, extract archives safely, import into Godot, review visually,
  check Android performance, and update provenance. Use for any request that brings an outside
  asset into this game — a material, HDRI, model, prop kit, UI pack or audio — and for deciding
  which of Poly Haven, ambientCG or Kenney fits. Covers the Storybook Voxel Realism art direction, mobile
  budgets, the downloaded→verified→extracted→imported→integrated status ladder, and offline runtime
  rules. Not for authoring original art, and not for starting game production.
---

# Asset library workflow — ELARUNE: THE WORLDWEAVE

This is the orchestration skill. The three provider skills (`polyhaven-assets`,
`ambientcg-assets`, `kenney-assets`) explain each connector in depth; this one decides **which**
to use, in what order, and what must be true before an asset may be called *integrated*.

## 1. Purpose

Bring outside assets into ELARUNE's Storybook Voxel Realism style without wrecking its art
direction, its frame budget, or its licensing position — and without ever losing track of where a
file came from.

## 2. Prerequisites

| Connector | Tools | Needed for |
| --- | --- | --- |
| `himesh-polyhaven-assets` | `polyhaven_*` | HDRIs, single materials, models |
| `himesh-ambientcg-assets` | `ambientcg_*` | Tiling PBR material stacks |
| `himesh-kenney-assets` | `kenney_*` | Stylised low-poly kits, props, UI, audio |

Each is a **separate** plugin. Any subset may be installed. If a tool set is missing, that provider
is simply unavailable — see §12. Never fabricate a result from a connector that is not present.

All three write only inside the project:

```
assets/external/polyhaven/
assets/external/ambientcg/
assets/external/kenney/
```

with a `manifest.json` per provider.

## 3. Choosing a provider

| Need | Provider | Why |
| --- | --- | --- |
| Sky / environment lighting | Poly Haven | HDRI set |
| One believable surface (wood, plaster, ground) | Poly Haven | Fast single-map pull, MD5 verified |
| Full PBR stack that must tile at a real scale | ambientCG | Colour + normal + roughness + AO + metalness |
| Low-poly props, kits, furniture, UI, simple audio | Kenney | Stylised, CC0, matches the voxel block scale |
| Hero architecture reference | ambientCG or Poly Haven | Choose by licence record and download size |
| Anything paid or account-gated | **none** | Stop and report; never bypass |

Tie-breakers: prefer the provider whose licence record is simplest to prove; prefer the smaller
download; prefer the option that fits the art direction with less conversion.

## 4. The pipeline

### Step 1 — Request
Write down what is needed in game terms: *“mossy stone ground for the shrine path, seen from 1.6 m
eye height, tiling about every 2 m.”* Vague requests produce wrong assets.

### Step 2 — Search
- Poly Haven: `polyhaven_search_assets {query, type, category, limit}`
- ambientCG: `ambientcg_search_assets {q, type, limit}`
- Kenney: `kenney_search_packs {query, category}` → owner browses the official page

### Step 3 — Shortlist
Keep 2–3 candidates. Reject anything obviously wrong (indoor wood for an outdoor bridge, cartoon
proportions that fight the world).

### Step 4 — Metadata
- `polyhaven_get_asset {asset_id}` / `polyhaven_get_download_options {asset_id}`
- `ambientcg_get_asset {asset_id}` / `ambientcg_get_download_options {asset_id}`
- `kenney_get_pack_details {page_url, title, licence, format}`

Record: licence, author, resolution options, file sizes, map list.

### Step 5 — Owner approval
Ask before anything enters the shipped game. State: what it is, where from, licence, size, why it
fits. For Kenney this is mandatory — the owner must also supply the official link and say what the
page indicated about price.

### Step 6 — Download
Always with explicit confirmation:
- `polyhaven_download_asset {…, confirm_download: true}`
- `ambientcg_download_asset {…, confirm_download: true}`
- `kenney_download_pack {…, confirm_download: true, owner_confirmed_free: true, price_confirmation: "…"}`

One file or one archive per call. Never bulk.

### Step 7 — Integrity check
- Poly Haven: `hash_verified` must be `true` (API publishes MD5).
- ambientCG / Kenney: `sha256` is **locally calculated**; `hash_verified` is `false` by design.
  Compare `bytes` with the API's stated size where available.
- Confirm the file signature: JPEG `FF D8 FF`, PNG `89 50 4E 47`, ZIP `50 4B 03 04`.

### Step 8 — Safe extraction (archives only)
1. Extract into `assets/external/<provider>/_staging/<asset_id>/`.
2. List entries first; reject absolute paths, `..` segments, symlinks, device entries.
3. Extract; never execute anything.
4. Inspect the map set; keep the original archive.
5. Delete staging content after copying what is needed.

### Step 9 — Godot import
Copy only required files into the project asset tree (e.g. `assets/materials/wood/`). Let Godot
import them; do not hand-edit `.import` files.

### Step 10 — Visual review
Look at it in the actual scene at player scale. Check palette, texel density, silhouette language,
material response. If it clashes, stop and reconsider — do not "fix it later" by stacking filters.

### Step 11 — Android performance check
- Texture sizes: 1K default, 2K hero only, never 4K/8K for mobile.
- Unique materials: each one is a draw call and a shader variant; consolidate.
- Meshes: check polycount and bounding box against the player's world scale.
- Audio: compressed, streamed where long.
- Test on target hardware; an editor preview on desktop proves nothing about a phone.

### Step 12 — Manifest update
Only now may status advance. Update `import_status` and `intended_use` in the provider manifest.

## 5. The status ladder — never skip a rung

| Status | Means | Proof required |
| --- | --- | --- |
| `downloaded` | Bytes are on disk | `ok: true` + `bytes` |
| `verified` | Integrity checked | Provider hash matched, or local SHA-256 + size confirmed |
| `extracted` | Archive safely unpacked | Entries inspected, staging populated |
| `imported` | Godot has imported it | Files in the asset tree, `.import` generated |
| `integrated` | Used in a real scene | Visible in-game, reviewed, budget-checked |

**A successful download is not an import.** Never write "imported" because a file exists.

## 6. Art direction rules

ELARUNE: THE WORLDWEAVE is a single-player fantasy open-world life-simulation adventure RPG.
Its visual target is **Storybook Voxel Realism**: stylised voxel-inspired architecture and chunky
silhouettes, sculpted low-poly or voxel-hybrid terrain, hand-painted colour accents, expressive
character forms, physically based material response and cinematic lighting. It should look like a
beautiful fantasy diorama the player can enter and explore at human scale — not pure Minecraft
block art, flat low-poly art or photorealistic AAA art.

Different regions may lean Japanese, alpine, pastoral, coastal, mystical, volcanic or ancient while
sharing consistent shape language, scale rules, material treatment and lighting principles.

The creative bible at `docs/design/ELARUNE_THE_WORLDWEAVE_SINGLE_PLAYER_CREATIVE_BIBLE_V2.txt`
is authoritative for palette, regions and style. Re-read it before applying the rules below.

- **Palette:** regional palettes, rich but controlled — vivid colour that keeps clear value contrast and
  visual hierarchy. Avoid neon and hyper-saturated scans.
- **Scale:** consistent world scale. A photoreal door texture on a doorway narrower than the block scale reads wrong.
- **Texel density:** uniform across surfaces at similar distance; mismatched density is the fastest
  way to make a scene look assembled rather than built.
- **Material response:** stylised, physically based response — tactile and distinct per material. Wood
  must not read as car paint, stone must not read as plastic.
- **Silhouette language:** readable silhouettes — buildings, creatures, plants and landmarks stay
  identifiable from a distance. Chunky forms; photoreal high-poly props fight this.
- **Conversion over denial:** if a photoreal material is exactly right, convert it deliberately
  (reduce contrast, quantise palette, resize) — and record that you did.

Storybook Voxel Realism material vocabulary: weathered timber, carved stone, bamboo, thatch, clay
and ceramic roof tile, moss, gravel, soil, water margin, plaster, fabric, rope, crystal and metal.

## 7. Mobile budget

| Budget item | Guideline |
| --- | --- |
| Texture resolution | 1K default; 2K for hero surfaces; 4K/8K only with a written justification |
| Unique materials | Consolidate; prefer a shared master material with parameters |
| Draw calls | Batch by material; avoid one material per prop |
| Mesh density | Low-poly first; check against the block scale |
| Audio | Compressed, short, streamed if long |
| Runtime | Must hold frame rate on the actual target phone |

Prefer LOD, texture atlases, shared trim sheets and instancing over unique high-detail assets.

## 8. Failure handling and limits

- **Retries:** at most one retry per asset, then report the failure. No loops.
- **Size caps:** 100 MiB per file, 250 MiB per run (server-enforced). A larger `max_bytes` is
  rejected, not clamped.
- **Overwrite:** refused by default. Only use `overwrite: true` after confirming intent.
- **Duplicates:** before downloading, check the provider manifest and the asset tree for the same
  asset id. Prefer reusing the existing file over re-downloading.
- **Corrupt manifests:** the servers refuse to overwrite an unreadable `manifest.json`. Repair or
  archive it by hand; never let a tool silently discard history.
- **Host/redirect violations:** stop. Never route around a rejection.

## 9. Secrets and offline runtime

- **Connectors are development-time tools.** They are not part of the game.
- The shipped build must contain every required asset **locally**. Nothing may fetch Poly Haven,
  ambientCG or Kenney at runtime.
- **No API keys, tokens or credentials** in the project, manifests, ZIPs or Git. None of the three
  providers needs one.
- No mandatory network calls at runtime, ever.

## 10. Attribution obligations

| Provider | Obligation |
| --- | --- |
| Poly Haven | Assets CC0; **API use requires a visible "Powered by Poly Haven" credit** |
| ambientCG | CC0; attribution appreciated, not required; keep the licence record |
| Kenney | CC0; credit optional; never use the Kenney logo as the game logo |

Keep a single credits list in the project and update it as assets are integrated — not at the end.

## 11. Worked example

```
Request: "mossy stone for the shrine path"

1. polyhaven_search_assets {"query":"mossy stone","limit":5}      -> 3 candidates
2. polyhaven_get_asset    {"asset_id":"…"}                        -> confirm artist/tags
3. polyhaven_get_download_options {"asset_id":"…","resolution":"1k"} -> Diffuse, nor_gl, Rough
4. Owner approval: "1k set, CC0, ~2 MB total, fits the palette"    -> approved
5. polyhaven_download_asset {"…","confirm_download":true}          -> bytes, hash_verified=true
6. Integrity: hash_verified true, JPEG signature ok
7. No archive to extract (individual maps)
8. Copy to assets/materials/ground/shrine_path/
9. Godot imports; assign albedo/normal/roughness
10. Visual review at player scale
11. Android check: 1k maps, one material, no extra draw calls
12. Manifest: import_status "integrated", intended_use "shrine path ground"
```

## 12. Fallback when a connector is missing

If `polyhaven_*`, `ambientcg_*` or `kenney_*` tools are absent:

1. Do not simulate tool output. Do not scrape.
2. Tell the owner which plugin is missing and that it must be installed, enabled and approved
   (Settings → Coding → Plugins, project scope, then approve `node {plugin:root}/server.js`).
3. Proceed manually if the owner agrees: they download into the correct `assets/external/<provider>/`
   folder; you record asset id, official URL, retrieval date, licence, size and SHA-256 by hand.
4. Continue the pipeline from Step 7.

## 13. Verification checklist

- [ ] A provider was chosen for a stated reason
- [ ] 2–3 candidates were compared, not just the first hit
- [ ] Metadata (licence, author, size) recorded before download
- [ ] Owner approval obtained before the asset entered the game
- [ ] Download used explicit confirmation
- [ ] Integrity checked (provider hash, or local SHA-256 + size + signature)
- [ ] Archives extracted in staging with entries inspected; nothing executed
- [ ] Godot imported the files; nothing hand-edited in `.import`
- [ ] Visual review at player scale done
- [ ] Mobile budget respected (resolution, materials, draw calls)
- [ ] Manifest status reflects reality — not one rung higher
- [ ] Credits list updated (including the Poly Haven API credit)
- [ ] No secrets and no runtime network dependency introduced

## 14. Related skills

- `polyhaven-assets` — API detail, variants, MD5 verification, API credit
- `ambientcg-assets` — API detail, `include` semantics, map channels, archive safety
- `kenney-assets` — honest manual handoff, price confirmation, CC0 handling
