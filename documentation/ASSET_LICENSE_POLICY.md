# Asset Licence Policy — Himesh & Lara (Offline 3D)

No third-party asset enters this project without a complete record and a verified licence.
This policy applies to models, textures, audio, music, fonts, shaders, plugins and reference
imagery alike.

## Mandatory record per asset

Every asset must have an entry containing all six fields. An asset missing any field is not
cleared for integration.

| Field | Meaning |
| --- | --- |
| Source | Exact URL or origin (site, author page, purchase receipt) |
| Licence | Licence name and version, e.g. CC0 1.0, CC BY 4.0, OFL 1.1, commercial single-seat |
| Author | Creator name, plus any additional credit required |
| Attribution | Exact credit text required, and where it must appear (in-game, docs, store page) |
| File hash | SHA-256 of the integrated file, to prove what was actually shipped |
| Integration location | Where it lives in this repo, e.g. `assets/models/props/chair.glb` |

## Integration rules

1. **Verify before download.** Confirm the licence permits commercial use, modification and
   redistribution-in-build *before* the asset is downloaded into the project.
2. **No unverified drops.** Never move a downloaded file directly into `assets/`. It enters only
   after its record exists.
3. **Record the hash after import.** Recompute SHA-256 of the final file as it sits in the repo;
   conversion or re-import can change bytes.
4. **Attribution is a deliverable.** If a licence requires credit, that credit is part of the
   product — treat a missing credit line as a release blocker.
5. **Keep licence texts.** Store the licence text or a link to it alongside the record; do not
   rely on memory or the marketplace page staying online.
6. **AI-generated content.** Record the tool, model and prompt provenance, and note any
   platform disclosure obligations (for example storefront AI-content declarations).
7. **Fonts are assets.** Font licences (OFL, commercial) must be recorded like any other asset.

## Prohibited

- Assets with no licence or an ambiguous one.
- Assets marked "for personal use only", "no modification", or "no redistribution" where the
  intended use violates those terms.
- Ripped, extracted or leaked assets from commercial games.
- Assets whose attribution cannot be satisfied in the shipped product.
- Bundling reference imagery (concept art, photos used only for guidance) into the final build.

## Licence-cleared defaults (recommended first stops)

Prefer sources with unambiguous, machine-readable licences: CC0 (public domain), CC BY 4.0
(attribution), OFL (fonts), and engine-native assets from the Godot Asset Library whose licence
field is populated. When two assets are equally good, choose the one with the simpler licence.

## Audit trigger

Before any public build or store submission, re-walk every record and confirm: licence still
applicable, hash still matches the shipped file, attribution present in the build, and no
prohibited asset slipped in during development.
