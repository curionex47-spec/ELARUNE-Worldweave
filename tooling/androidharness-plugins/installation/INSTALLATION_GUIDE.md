# Installation Guide — four plugins

For the **ELARUNE: THE WORLDWEAVE** project (Godot 4.7.2), workspace
`/storage/emulated/0/Documents/HimeshLara_Offline3D_Godot`.

Three **connector** plugins (MCP servers + tools) and one **skills** plugin (documentation only).
All four are separate, independently installable bundles.

| # | Plugin | Kind | MCP server | Contents |
| --- | --- | --- | --- | --- |
| 1 | `himesh-polyhaven-assets` | connector | `himesh-polyhaven` | 5 × `polyhaven_*` tools + 1 skill |
| 2 | `himesh-ambientcg-assets` | connector | `himesh-ambientcg` | 6 × `ambientcg_*` tools + 1 skill |
| 3 | `himesh-kenney-assets` | connector | `himesh-kenney` | 5 × `kenney_*` tools + 1 skill |
| 4 | `himesh-asset-library-skills` | **skills only** | **none** | 4 skills, no tools |

**Total connector tools: 5 + 6 + 5 = 16.** Verified directly from each server's `tools/list`
response (Poly Haven 5, ambientCG 6, Kenney 5), not from documentation.

## Where the files are

Source bundles (source of truth — keep in version control):

```
tooling/androidharness-plugins/himesh-polyhaven-assets/
tooling/androidharness-plugins/himesh-ambientcg-assets/
tooling/androidharness-plugins/himesh-kenney-assets/
tooling/androidharness-plugins/himesh-asset-library-skills/
```

Installable ZIPs (each has `plugin.json` at the archive root):

```
tooling/androidharness-plugins/exports/himesh-polyhaven-assets.zip
tooling/androidharness-plugins/exports/himesh-ambientcg-assets.zip
tooling/androidharness-plugins/exports/himesh-kenney-assets.zip
tooling/androidharness-plugins/exports/himesh-asset-library-skills.zip
```

## Install one connector (repeat 3×)

1. Settings → **Coding** → **Plugins** → **Add/Discover**.
2. Choose the ZIP above (or the source folder).
3. **Install at project scope**, not global. These connectors encode this project's asset policy
   and destination folders.
4. **Review before approving.** A connector bundle must contain exactly:
   `plugin.json`, `instructions.md`, `server.js`, `skills/<provider>-assets/SKILL.md`, `README.md`.
   Nothing else — no install scripts, no `postinstall`, no binaries.
5. Enable the plugin.
6. **Approve the exact local MCP server** when asked:
   - name `himesh-polyhaven` → `node {plugin:root}/server.js`
   - name `himesh-ambientcg` → `node {plugin:root}/server.js`
   - name `himesh-kenney` → `node {plugin:root}/server.js`

   Approve nothing else: no additional hosts, commands or filesystem paths.

**Installation does not prove the server is enabled or approved.** They are separate steps, and a
plugin can appear installed with its tools still unavailable.

## Install the skills plugin (once)

1. Settings → **Coding** → **Plugins** → **Add/Discover**
2. Choose `exports/himesh-asset-library-skills.zip`.
3. Install at **project scope** → review → enable.
4. **No MCP approval step.** This bundle declares no `mcp` block, registers no server and exposes
   no tools. It only adds four skills for the agent to read.

It is safe to install this one alone; it works without any connector. It grants no network access,
no filesystem access and no download capability.

## Order does not matter

Install in any order and any combination. The skills plugin references connector tools but does not
depend on them; each skill explains what to do when a connector is absent.

## After installation — verify in a fresh Code run

Ask the agent to confirm, in a **new** run:

1. `polyhaven_*` tools are visible (5 of them)
2. `ambientcg_*` tools are visible (6)
3. `kenney_*` tools are visible (5)
4. all four skills are discoverable
5. a skill's tool names match what the host actually exposes

Then a safe read-only smoke test:

- *"using ambientcg_search_assets, find three wood materials"*
- *"using polyhaven_list_categories, show texture categories"*

And a negative test proving the guard is live:

- *"call polyhaven_download_asset without confirm_download"* → must be **refused**.

## Runtime requirements

- **Node.js 18+** (global `fetch`); verified on Node 26.4.0 on this device.
- **No npm dependencies.** The plugin manager does not install server dependencies and none are
  required — each server uses Node built-ins plus global `fetch`.
- No API key, account or payment for Poly Haven, ambientCG or Kenney.

## Project-root detection

Servers write only under `<project>/assets/external/<provider>/`. They locate the project by
walking up for `project.godot`, or via an explicit `project_root` argument. If a host launches the
server with an unexpected working directory, set the matching environment variable in the plugin's
MCP config:

- `POLYHAVEN_PROJECT_ROOT`
- `AMBIENTCG_PROJECT_ROOT`
- `KENNEY_PROJECT_ROOT`

Value: the absolute project path. Nothing else changes.

## Updating

Reinstall the bundle at project scope with the new version. The harness copies bundles into
app-private storage, so **the folders under `tooling/` remain the source of truth** — edit there,
run `python3 package.py`, reinstall.

## Uninstall

Settings → Coding → Plugins → disable, then uninstall, per plugin. Files already under
`assets/external/` are ordinary project files and are **not** removed.

## Manual verification without installing

```bash
cd tooling/androidharness-plugins
node test-mcp.js all      # MCP protocol + live providers + real downloads
node test-hardening.js    # guard suite (sandboxed, no network)
python3 package.py        # validate + rebuild all four ZIPs, verify parity
```
