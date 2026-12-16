# Android export preset (documented template)

`export_presets.cfg` is git-ignored because Godot writes signing paths into
it. Recreate the preset locally from this template; never commit keystores,
passwords or `export_credentials.cfg`.

Critical settings for ELARUNE:

- Platform: Android, package `com.elarune.worldweave` (owner to confirm),
  arm64-v8a, min SDK 24, target SDK per installed templates (Godot 4.7.2).
- **Include filters (non-resource files): `*.glb`** — the runtime asset
  loader reads dequantised GLBs from `assets/external/3dassets-dev/runtime/`
  via `GLTFDocument.append_from_file`, so they must ship as loose files in
  the PCK, not only as imported scenes. Without this filter the village
  props silently vanish in exported builds.
- Exclude filters: `tooling/*, reports/*, docs/*` and the original
  quantised GLBs under `assets/external/3dassets-dev/models/` (17/18 fail
  Godot import with KHR_mesh_quantization; runtime copies are canonical).
- Renderer: Mobile. Orientation: landscape. Immersive mode on.
- No internet permission: ELARUNE is fully offline; do not enable network
  permissions in the preset.

Verify after export: unzip the APK/PCK listing and confirm
`assets/external/3dassets-dev/runtime/*.glb` entries exist (18 files),
then check the in-game log line
`[Hearthvale] imported assets: 62/62 placed, 0 skipped, 18/18 models loaded`.
