# Development Rules — Himesh & Lara (Offline 3D)

These rules are binding for every session working in this repository. They exist to keep the
project reproducible, offline-capable and legally clean.

## 1. New project only

This is a fresh Godot 4.7.2 project. Never import, copy or reference source from the previous
Three.js / Fable project. Do not mix web-engine code, shaders or asset formats into this
codebase. If a concept is worth carrying over, reimplement it from scratch in GDScript.

## 2. Engine and language

- Godot 4.7.2 Standard, GDScript-first.
- Static typing preferred: declare types on variables, parameters and return values.
- No C# / .NET unless the owner explicitly requests it — it changes export requirements.
- Keep `project.godot` changes minimal and intentional; document any change that affects
  rendering, physics or platform support.

## 3. Renderer policy

- **Mobile renderer is the initial baseline.** It matches the target (phone/tablet) and supports
  the effects this project intends to use.
- The **Compatibility** renderer is a fallback only, adopted after actual device testing shows
  the Mobile renderer is unusable on the target hardware. Do not switch pre-emptively.
- Never claim a renderer choice is "faster on device" without measuring on the device.

## 4. Third-party assets

Every asset requires a recorded record **before** it enters the project: source, licence,
author/attribution requirements, file hash, and integration location. See
`documentation/ASSET_LICENSE_POLICY.md`. No asset may be downloaded straight into the game
without licence verification.

## 5. Offline-first, no mandatory network

The finished game must run fully offline. No mandatory network calls at runtime, no telemetry,
no remote asset fetching, no login walls, no online-only features. If an optional online feature
is ever added, its absence must never break play.

## 6. Secrets never enter Git

No credentials, API keys, tokens, signing keystores or passwords in the repository.
`.gitignore` already blocks `*.keystore`, `*.jks`, `*.p12`, `*.pem`, `.env`, `export_presets.cfg`
and `.godot/` (which holds `export_credentials.cfg`). Never bypass these rules to "make a build
work"; use environment variables or a locally restored file instead.

## 7. One writer, many readers

One main agent owns source modifications. Research subagents stay read-only unless tasks are
explicitly partitioned. This prevents two agents editing the same file and silently overwriting
each other.

## 8. Checkpoints

Create a checkpoint (Git commit) before risky changes and after each completed milestone. Commit
messages should describe what changed and why. Never commit generated caches, build output or
machine-specific files.

## 9. Honesty about verification

Never report a test as passed unless it actually ran and produced a passing result. If something
could not be verified — no Godot binary, no GUI access, no device — say so plainly rather than
implying success. "Unverified" is an acceptable and expected status.

## 10. Scope discipline

Do not create content, systems or folders that are speculative. Do not create empty directories
for appearance. Every file added should have a current, stated purpose.

## 11. Engine version pinning

The project targets **4.7.2**. Export templates must match exactly. Do not open the project in a
different engine version without a deliberate, recorded migration decision — forward migration
rewrites `.godot/`, import metadata and `project.godot` feature tags.
