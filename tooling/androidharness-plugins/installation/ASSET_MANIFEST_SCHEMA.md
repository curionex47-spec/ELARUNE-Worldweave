# Asset Manifest Schema

Every connector writes to `assets/external/<provider>/manifest.json` — an **array** of records,
appended on each successful download or licence record. New records are appended; existing ones are
never rewritten.

`provider` is one of `polyhaven` | `ambientcg` | `kenney`.

## Record fields

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `provider` | string | yes | `polyhaven`, `ambientcg` or `kenney` |
| `asset_id` | string | yes* | Provider asset/pack identifier (Kenney: slugified pack name) |
| `display_name` | string | no | Human-readable name |
| `pack_name` | string | no | Kenney only: pack title |
| `file_kind` | string | no | Poly Haven file kind (`Diffuse`, `nor_gl`, `Rough`, …) |
| `resolution` | string | no | Poly Haven resolution key (`1k`, `2k`, `4k`) |
| `format` | string | no | Poly Haven format key (`jpg`, `png`, `gltf`) |
| `variant_attributes` | string | no | ambientCG variant label (`1K-JPG`, `2K-PNG`) |
| `extension` | string | no | ambientCG extension (`zip`) |
| `source_page` | string | yes | Official human-facing page URL |
| `api_reference` | string | no | Exact API URL used to resolve the variant |
| `download_url` | string | yes | URL the bytes came from |
| `retrieved_utc` | string (ISO 8601) | yes | Retrieval timestamp, UTC |
| `license` | string | yes | Licence as verified at retrieval |
| `attribution` | string | no | Required credit text and where it must appear |
| `author` | string | no | Creator, when the provider supplies it |
| `bytes` | integer | yes | Exact file size written |
| `md5_expected` | string | no | Hash published by the provider (Poly Haven) |
| `md5_actual` | string | no | Hash computed after download (Poly Haven) |
| `sha256` | string | no | Hash computed after download (ambientCG, Kenney) |
| `checksum_type` | string | no | `locally_calculated_sha256` when no provider hash exists |
| `provider_published_hash` | string/null | no | The provider's own hash value, or `null` when none is published |
| `hash_verified` | boolean | yes | `true` only when compared against a provider-published hash |
| `hash_note` | string | no | Explains why a hash is absent or unverified |
| `local_path` | string | yes | Project-relative path of the written file |
| `import_status` | string | yes | `pending`, `imported_manually`, … |
| `acquisition_mode` | string | no | Kenney: `owner_supplied_official_link`, `manual_record` |
| `owner_confirmed_free` | boolean | no | Kenney: owner confirmed on the official page that this pack is free |
| `price_confirmation` | string | no | Kenney: verbatim statement of what the page said about price |
| `intended_use` | string | no | Why the asset was fetched (style/zone/material intent) |
| `notes` | string | no | Free text |

\* Poly Haven and ambientCG always include `asset_id`; Kenney may substitute `pack_name`.

## Example (Poly Haven, verified in testing)

```json
[
  {
    "provider": "polyhaven",
    "asset_id": "yellow_plaster_02",
    "display_name": "yellow_plaster_02",
    "file_kind": "Diffuse",
    "resolution": "1k",
    "format": "jpg",
    "source_page": "https://polyhaven.com/a/yellow_plaster_02",
    "api_reference": "https://api.polyhaven.com/files/yellow_plaster_02",
    "download_url": "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/yellow_plaster_02/yellow_plaster_02_diff_1k.jpg",
    "retrieved_utc": "2026-12-10T11:47:02.418Z",
    "license": "CC0 1.0 Universal (asset content)",
    "attribution": "Optional for assets. Required for the live API: \"Powered by Poly Haven\".",
    "author": "See polyhaven_get_asset authors field",
    "bytes": 647343,
    "md5_expected": "633b0c9fb1c6511fb20444278c9a4666",
    "md5_actual": "633b0c9fb1c6511fb20444278c9a4666",
    "hash_verified": true,
    "local_path": "assets/external/polyhaven/textures/yellow_plaster_02/yellow_plaster_02_Diffuse_1k.jpg",
    "import_status": "pending",
    "intended_use": "connector integration test"
  }
]
```

## Example (ambientCG)

```json
{
  "provider": "ambientcg",
  "asset_id": "Wood099",
  "variant_attributes": "1K-JPG",
  "extension": "zip",
  "download_url": "https://ambientcg.com/get?file=Wood099_1K-JPG.zip",
  "bytes": 2906408,
  "sha256": "0079225aac7c93679f1a263a79f1d698c15069cea6e5898a262a489083eb7558",
  "hash_verified": false,
  "hash_note": "ambientCG public API does not publish per-file hashes; size and SHA-256 recorded for provenance."
}
```

## Rules

1. `hash_verified` is `true` **only** when compared against a provider-published hash. Recording a
   self-computed hash is provenance, not verification — say so in `hash_note`.
2. When a provider publishes no hash, record `checksum_type: "locally_calculated_sha256"`,
   `provider_published_hash: null` and `hash_verified: false`. A locally calculated checksum proves
   the file on disk matches the record — **never** that the publisher vouches for it.
3. `retrieved_utc` is the actual retrieval moment, not the build date.
4. `local_path` is always project-relative and always inside `assets/external/<provider>/`.
5. `import_status` starts as `pending`; advance it only as each step actually completes
   (`downloaded` → `verified` → `extracted` → `imported` → `integrated`).
6. Never edit a historical record to match a newer file — append a new record instead.
7. A successful download is **not** an import. Never write `imported` because a file exists.

## Consumers

- The credits/attribution build step reads `attribution` and `license` across all three manifests.
- A licence audit before release re-walks every record against the shipped file hashes.
