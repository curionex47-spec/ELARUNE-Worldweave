# Security and Licence Policy — asset connectors

Applies to `himesh-polyhaven-assets`, `himesh-ambientcg-assets`, `himesh-kenney-assets`
(connectors with MCP servers) and `himesh-asset-library-skills` (documentation only).

## 1. Network scope

Each connector talks only to its own provider over HTTPS, with an honest User-Agent
(`HimeshLaraAssetConnector/1.0`). No impersonation, no proxies, no third-party CDNs beyond the
provider's own, no telemetry, no analytics.

The skills plugin makes **no network requests at all**.

## 2. Request and redirect validation

- Initial downloads must be `https` and on the provider's strict allow-list.
- **Redirects are handled manually**, never followed automatically. Every `Location` is validated
  **before** the next request is issued.
- Rejected: non-`https` schemes, URLs with embedded credentials (`user:pass@`), unapproved hosts,
  look-alike hosts (`dl.polyhaven.org.evil.com`), missing `Location`, redirect loops, and more than
  **3** hops.
- Redirect response bodies are cancelled; only the final response is read.

**ambientCG two-tier allow-list** (verified 2026-12-10):

| Host | Initial URL | Redirect target |
| --- | --- | --- |
| `ambientcg.com`, `www.ambientcg.com` | yes | yes |
| `acg-download.struffelproductions.com` | **no** | yes |

The CDN is ambientCG's own; it is reachable only through the provider's 302 and is never accepted
as a starting point.

## 3. Filesystem containment

- Everything lands under `<project>/assets/external/<provider>/`. Nothing else is writable.
- The project root is resolved with `realpathSync`; the provider folder is verified to be inside it.
- Absolute destinations are rejected. `../` traversal is rejected. Symlink escapes are rejected by
  comparing **real** paths, and the destination parent is **re-verified immediately before the
  rename** (TOCTOU window).
- No tool can read, list or delete arbitrary files. The only deletion is of a server's own `.part`
  file after a failed transfer.

## 4. Download safeguards

| Guard | Value |
| --- | --- |
| Single-file cap | 100 MiB — a larger `max_bytes` is **rejected, not clamped** |
| Per-run cap | 250 MiB per server process |
| Enforcement | counted on **streamed bytes**, not only `Content-Length` |
| Malformed `Content-Length` | ignored; the stream is still counted |
| Temp file | `<dest>.part.<random hex>`, opened exclusively (`wx`) |
| Commit | atomic `rename` after all checks pass |
| Hash | Poly Haven MD5 verified **before** the rename against the API value |
| Signature | magic bytes checked (JPEG/PNG/ZIP/GLB/OGG/RIFF); mismatch discards the file |
| Error pages | `text/html` and any `json` content type refused |
| Overwrite | refused unless `overwrite: true` |
| Confirmation | `confirm_download: true` required by every download tool |
| Execution | nothing downloaded is ever executed, extracted or installed |

A failed transfer leaves no partial file and never damages an existing one.

## 5. Manifest integrity

- Manifest writes are serialised by a promise-chain mutex and committed with an atomic rename, so
  concurrent downloads cannot lose records.
- A corrupt or unreadable `manifest.json` is **preserved**, not overwritten: the server refuses and
  reports. History is never silently discarded.

## 6. Kenney: no scraping, no assumed prices

`kenney.nl/robots.txt` disallows `/assets/`, `/downloads/` and `/files/` for `User-agent: *` and
blocks AI crawlers outright. The plugin performs **no** automated catalogue access.

Because price cannot be verified automatically, `kenney_download_pack` requires **both**:

- `owner_confirmed_free: true` — the owner confirmed on the official page that this individual
  pack is free and licensed for this project, and
- `price_confirmation` — a non-empty statement of what the page said, stored verbatim.

The paid All-in-1 bundle is refused by name and URL. Nothing is ever purchased.

## 7. Checksum honesty

| Provider | Provider-published hash? | What is recorded |
| --- | --- | --- |
| Poly Haven | Yes (MD5 in `/files`) | `hash_verified: true` when it matches |
| ambientCG | **No** | `checksum_type: "locally_calculated_sha256"`, `provider_published_hash: null`, `hash_verified: false` |
| Kenney | **No** | same as ambientCG |

A locally calculated SHA-256 proves only that the file recorded is the file still on disk. **It is
never described as provider-verified.**

## 8. Secrets

No API key, token or account is required by any connector. Nothing is read from the environment
except the optional project-root variables. No credentials are stored, logged or written to
manifests. The skills plugin contains documentation only — no secrets, no binaries, no assets.

## 9. Licence obligations

**Poly Haven** — assets CC0 1.0 (commercial use, modification and redistribution allowed, no
attribution required for the files). **The live API requires a visible "Powered by Poly Haven"
credit** in the product; add it to the credits screen and treat its absence as a release blocker.
The two conditions are separate and both apply.

**ambientCG** — CC0; verify <https://ambientcg.com/license> before shipping. Attribution is
appreciated, not required. A Patreon token only unlocks early access; never solicit payment or
require an account.

**Kenney** — CC0 / public domain per Kenney; attribution optional. Read each pack's own
`license.txt`. Never use the Kenney logo as the game's logo; never imply endorsement.

## 10. Offline runtime

Connectors are **development-time tools**. The shipped game must contain every required asset
locally and must make no runtime network calls. No connector code ships in the build.

## 11. Review obligations before shipping

1. Re-read every manifest record; confirm the licence still applies.
2. Confirm the shipped file still matches its recorded hash.
3. Confirm required credits appear in the build (Poly Haven API credit especially).
4. Confirm no paid or early-access content was mixed with free content.
5. Confirm the Kenney logo is not used as the game's logo.
6. Confirm no secrets and no runtime network dependency slipped in.

## 12. Reporting a problem

If a provider changes its API, adds a gate or changes its terms: stop using the affected tool,
record the failure in the test report, and update the plugin. **Never** work around access controls.
