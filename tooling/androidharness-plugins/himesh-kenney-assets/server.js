#!/usr/bin/env node
/*
 * himesh-kenney-assets — MCP server (stdio, JSON-RPC 2.0, newline-delimited).
 *
 * Self-contained: Node built-ins + global fetch only. No npm dependencies.
 *
 * IMPORTANT ACCESS LIMITATION (verified 2026-12-10):
 *   Kenney publishes NO documented public API. https://kenney.nl/robots.txt says:
 *       User-agent: *        ->  Disallow: /assets/ , /downloads/ , /files/
 *       (and Disallow: / for GPTBot, ClaudeBot, CCBot, PerplexityBot, ...)
 *   Therefore this plugin does NOT crawl or scrape the catalogue. Automated
 *   catalogue parsing would violate the published terms.
 *
 *   What this server does instead:
 *     - returns official catalogue URLs for a human to open in a browser
 *     - records pack details and licence provenance supplied by the owner
 *     - downloads ONLY from an explicit official kenney.nl URL the owner
 *       obtained in a browser, with confirmation, size caps and atomic writes
 *
 * This is the "manual official-link handoff" mode. It is not a fabricated API.
 */
'use strict';

const fs = require('fs');
const fsp = fs.promises;
const path = require('path');
const crypto = require('crypto');

const SERVER_NAME = 'himesh-kenney-assets';
const SERVER_VERSION = '1.0.0';
const PROVIDER = 'kenney';
const CATALOGUE_URL = 'https://kenney.nl/assets';
const LICENCE_URL = 'https://kenney.nl/support';
const ROBOTS_URL = 'https://kenney.nl/robots.txt';
const ALLOWED_DOWNLOAD_HOSTS = ['kenney.nl', 'www.kenney.nl'];
const DEFAULT_MAX_BYTES = 100 * 1024 * 1024;
const RUN_CAP_BYTES = 250 * 1024 * 1024;
const PROJECT_MARKER = 'project.godot';

let runBytes = 0;

function log(...a) { process.stderr.write('[kenney] ' + a.join(' ') + '\n'); }
function fail(msg) { const e = new Error(msg); e.tool = true; return e; }

function toInt(v, dflt, min, max) {
  const n = typeof v === 'number' ? v : Number.parseInt(v, 10);
  if (!Number.isFinite(n)) return dflt;
  return Math.min(max, Math.max(min, Math.trunc(n)));
}

/* ------------------------------------------------- project root discovery */
const ROOT_ENV = 'KENNEY_PROJECT_ROOT';

function findRootFrom(start) {
  let dir = path.resolve(start);
  for (let i = 0; i < 12; i++) {
    try {
      const marker = path.join(dir, PROJECT_MARKER);
      if (fs.existsSync(marker) && fs.statSync(marker).isFile()) return dir;
    } catch { /* ignore */ }
    const parent = path.dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }
  return null;
}

function projectRoot(explicit) {
  for (const c of [explicit, process.env[ROOT_ENV], process.env.HARNESS_WORKSPACE, process.env.HARNESS_PROJECT_ROOT, process.cwd(), __dirname]) {
    if (!c || typeof c !== 'string') continue;
    const r = findRootFrom(c);
    if (r) return r;
  }
  throw fail('Could not locate the Godot project root (no project.godot found). ' +
    'Set ' + ROOT_ENV + ' to the absolute project path, or pass project_root explicitly.');
}

function insideDir(parent, child) {
  return child === parent || child.startsWith(parent + path.sep);
}

async function resolveDestination(root, relative) {
  if (typeof relative !== 'string' || !relative.trim()) throw fail('destination is required');
  if (path.isAbsolute(relative)) throw fail('destination must be relative, not absolute');
  if (relative.includes('\0')) throw fail('invalid destination');

  let rootReal;
  try { rootReal = fs.realpathSync(root); } catch { throw fail('project root does not exist: ' + root); }

  const external = path.join(rootReal, 'assets', 'external');
  await fsp.mkdir(path.join(external, PROVIDER), { recursive: true });

  const baseReal = fs.realpathSync(path.join(external, PROVIDER));
  if (!insideDir(rootReal, baseReal)) {
    throw fail('provider folder resolves outside the project root (symlinked parent rejected)');
  }

  const abs = path.resolve(baseReal, relative);
  if (!insideDir(baseReal, abs)) throw fail('destination escapes the allowed folder (path traversal rejected)');

  let probe = path.dirname(abs);
  while (!fs.existsSync(probe) && probe !== path.dirname(probe)) probe = path.dirname(probe);
  const probeReal = fs.realpathSync(probe);
  if (!insideDir(baseReal, probeReal)) {
    throw fail('destination resolves outside the allowed folder via a symlink (rejected)');
  }
  return abs;
}

function verifyParentStillContained(root, absDest) {
  const baseReal = fs.realpathSync(path.join(root, 'assets', 'external', PROVIDER));
  const parentReal = fs.realpathSync(path.dirname(absDest));
  if (!insideDir(baseReal, parentReal)) {
    throw fail('destination parent changed to an unapproved location before write (rejected)');
  }
}

/* ------------------------------------------------------------- URL safety */
const REDIRECT_CODES = new Set([301, 302, 303, 307, 308]);
const MAX_REDIRECTS = 3;

function validateTarget(rawUrl, base) {
  let u;
  try { u = base ? new URL(rawUrl, base) : new URL(rawUrl); }
  catch { throw fail('malformed URL: ' + String(rawUrl).slice(0, 120)); }
  if (u.protocol !== 'https:') throw fail('only https URLs are allowed (got ' + u.protocol + ')');
  if (u.username || u.password) throw fail('URLs with embedded credentials are rejected');
  if (!ALLOWED_DOWNLOAD_HOSTS.includes(u.hostname)) {
    throw fail('host not allowed: ' + u.hostname + '. Allowed: ' + ALLOWED_DOWNLOAD_HOSTS.join(', '));
  }
  return u.href;
}

async function fetchWithRedirects(url, opts = {}) {
  const fetchImpl = opts.fetchImpl || fetch;
  const timeout = opts.timeout || 180000;
  let current = validateTarget(url);
  const visited = new Set([current]);
  const chain = [];

  for (let i = 0; i <= MAX_REDIRECTS; i++) {
    const res = await fetchImpl(current, {
      redirect: 'manual',
      headers: { 'User-Agent': UA, Accept: '*/*' },
      signal: AbortSignal.timeout(timeout),
    });

    if (!REDIRECT_CODES.has(res.status)) return { res, finalUrl: current, chain };

    const location = res.headers.get('location');
    try { if (res.body && typeof res.body.cancel === 'function') await res.body.cancel(); } catch { /* ignore */ }
    if (!location) throw fail('redirect ' + res.status + ' without a Location header');

    chain.push({ from: current, status: res.status });
    const next = validateTarget(location, current);
    if (visited.has(next)) throw fail('redirect loop detected at ' + next);
    visited.add(next);
    current = next;
  }
  throw fail('too many redirects (limit ' + MAX_REDIRECTS + ')');
}

function sniffMagic(buf) {
  if (!buf || buf.length < 4) return 'unknown';
  const b = buf;
  if (b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return 'jpeg';
  if (b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return 'png';
  if (b[0] === 0x50 && b[1] === 0x4b && (b[2] === 0x03 || b[2] === 0x05 || b[2] === 0x07)) return 'zip';
  if (b[0] === 0x67 && b[1] === 0x6c && b[2] === 0x54 && b[3] === 0x46) return 'glb';
  if (b[0] === 0x4f && b[1] === 0x67 && b[2] === 0x67 && b[3] === 0x53) return 'ogg';
  if (b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46) return 'riff';
  return 'unknown';
}

function expectedKindForExt(ext) {
  const e = String(ext || '').toLowerCase().replace(/^\./, '');
  if (e === 'jpg' || e === 'jpeg') return 'jpeg';
  if (e === 'png') return 'png';
  if (e === 'zip') return 'zip';
  if (e === 'glb') return 'glb';
  if (e === 'ogg') return 'ogg';
  return null;
}

function assertKenneyUrl(raw, label) {
  try { return new URL(validateTarget(raw)); }
  catch (e) { throw fail(label + ': ' + e.message); }
}

async function downloadFile(url, absDest, opts) {
  const { maxBytes, expectedKind, hashAlgo = 'sha256', overwrite, root, fetchImpl } = opts;

  if (!Number.isInteger(maxBytes) || maxBytes < 1) throw fail('max_bytes must be a positive integer');
  if (maxBytes > DEFAULT_MAX_BYTES) throw fail('max_bytes exceeds the 100 MiB plugin ceiling; rejected, not clamped');
  if (!overwrite && fs.existsSync(absDest)) throw fail('destination already exists; pass overwrite=true');
  if (runBytes >= RUN_CAP_BYTES) throw fail('per-run 250 MiB cap reached; restart the server to reset');

  log('GET', url);
  const { res, finalUrl, chain } = await fetchWithRedirects(url, { fetchImpl });
  if (!res.ok) throw fail(`download failed: HTTP ${res.status} ${res.statusText}`);

  const ctype = (res.headers.get('content-type') || '').toLowerCase();
  if (ctype.startsWith('text/html')) {
    throw fail('refused: server returned an HTML page instead of a file (paywall, error page or login redirect)');
  }
  const clRaw = res.headers.get('content-length');
  let declared = null;
  if (clRaw !== null && clRaw !== undefined) {
    const n = Number(clRaw);
    if (Number.isFinite(n) && n >= 0) declared = n;
  }
  if (declared !== null && declared > maxBytes) throw fail(`file is ${declared} bytes, above max_bytes ${maxBytes}`);
  if (declared !== null && runBytes + declared > RUN_CAP_BYTES) throw fail('file would exceed the per-run cap');

  await fsp.mkdir(path.dirname(absDest), { recursive: true });
  const part = absDest + '.part.' + crypto.randomBytes(8).toString('hex');
  const hash = crypto.createHash(hashAlgo);
  let written = 0;
  let head = null;

  try {
    const fh = await fsp.open(part, 'wx');
    try {
      for await (const chunk of res.body) {
        written += chunk.length;
        if (written > maxBytes) throw fail('aborted: streamed file exceeded max_bytes');
        if (runBytes + written > RUN_CAP_BYTES) throw fail('aborted: per-run cap exceeded');
        if (!head) head = Buffer.from(chunk.subarray(0, 8));
        hash.update(chunk);
        await fh.write(chunk);
      }
    } finally {
      await fh.close();
    }

    const kind = sniffMagic(head);
    if (expectedKind && kind !== 'unknown' && kind !== expectedKind) {
      throw fail(`content signature mismatch: expected ${expectedKind}, found ${kind}. File discarded.`);
    }

    const digest = hash.digest('hex');
    verifyParentStillContained(root, absDest);
    await fsp.rename(part, absDest);

    runBytes += written;
    log('saved', absDest, written, 'bytes', chain.length ? `(${chain.length} redirect)` : '');
    return {
      bytes: written,
      md5: hashAlgo === 'md5' ? digest : null,
      sha256: hashAlgo === 'sha256' ? digest : null,
      hash: digest,
      hashAlgo,
      verified: false,
      kind,
      redirects: chain.length,
      finalUrl,
    };
  } catch (err) {
    await fsp.unlink(part).catch(() => {});
    throw err;
  }
}

let manifestChain = Promise.resolve();
function withManifestLock(fn) {
  const run = manifestChain.then(fn, fn);
  manifestChain = run.then(() => {}, () => {});
  return run;
}

async function recordManifest(root, entry) {
  return withManifestLock(async () => {
    const base = path.join(root, 'assets', 'external', PROVIDER);
    await fsp.mkdir(base, { recursive: true });
    const file = path.join(base, 'manifest.json');
    let arr = [];
    try {
      const parsed = JSON.parse(await fsp.readFile(file, 'utf8'));
      if (!Array.isArray(parsed)) throw new Error('manifest is not a JSON array');
      arr = parsed;
    } catch (e) {
      if (e && e.code !== 'ENOENT') {
        throw fail('existing manifest.json is unreadable (' + e.message + '); refusing to overwrite it');
      }
    }
    arr.push(entry);
    const tmp = file + '.tmp.' + crypto.randomBytes(8).toString('hex');
    await fsp.writeFile(tmp, JSON.stringify(arr, null, 2) + '\n', 'utf8');
    await fsp.rename(tmp, file);
    return path.relative(root, file);
  });
}

/* ------------------------------------------------------------------ tools */
const ROBOTS_NOTE =
  'Kenney publishes no public API, and kenney.nl/robots.txt disallows /assets/, /downloads/ and /files/ ' +
  'for automated agents. This plugin therefore does not crawl the catalogue: open the official page in a ' +
  'browser, choose a free pack, and pass its official download link back for a confirmed download.';

const tools = [
  {
    name: 'kenney_search_packs',
    description: 'Return the official Kenney catalogue URL(s) to browse for free packs. Did NOT crawl the site: kenney.nl robots.txt forbids automated access to /assets/. Browser navigation is required.',
    inputSchema: {
      type: 'object',
      properties: {
        query: { type: 'string', description: 'What you are looking for (e.g. "village props", "roof", "grass"). Echoed as a browsing hint; no request is sent to Kenney.' },
        category: { type: 'string', description: 'Browse hint, e.g. 3D, nature, buildings, furniture, props, UI, audio, vehicles, characters' },
      },
    },
  },
  {
    name: 'kenney_get_pack_details',
    description: 'Record details for one official Kenney pack page. Cannot fetch the page itself (robots). Returns a manual-verification record plus any owner-supplied facts.',
    inputSchema: {
      type: 'object',
      required: ['page_url'],
      properties: {
        page_url: { type: 'string', description: 'Official https://kenney.nl/assets/... page URL' },
        title: { type: 'string', description: 'Pack title as seen in the browser (optional)' },
        licence: { type: 'string', description: 'Licence as stated on the pack page (optional, e.g. "CC0 1.0")' },
        download_url: { type: 'string', description: 'Official download link seen in the browser (optional; kenney.nl only)' },
        format: { type: 'string', description: 'Published formats, e.g. "GLB, FBX, OBJ" (optional)' },
        notes: { type: 'string' },
      },
    },
  },
  {
    name: 'kenney_get_download_link',
    description: 'Explain how to obtain the official download link for a pack. Never guesses or scrapes a link.',
    inputSchema: {
      type: 'object',
      required: ['page_url'],
      properties: { page_url: { type: 'string', description: 'Official kenney.nl pack page URL' } },
    },
  },
  {
    name: 'kenney_download_pack',
    description: 'Download a FREE Kenney pack from an explicit official kenney.nl URL obtained by the owner in a browser. Requires confirm_download=true, owner_confirmed_free=true and a price_confirmation note. Rejects non-kenney hosts, HTML responses and oversized files; records provenance.',
    inputSchema: {
      type: 'object',
      required: ['download_url', 'pack_name', 'destination', 'confirm_download', 'owner_confirmed_free', 'price_confirmation'],
      properties: {
        download_url: { type: 'string', description: 'Exact official kenney.nl download URL (free packs only). Must have been obtained manually by the owner.' },
        pack_name: { type: 'string', description: 'Pack name, e.g. "Nature Kit"' },
        destination: { type: 'string', description: 'Relative path inside assets/external/kenney/, e.g. "packs/nature-kit.zip"' },
        confirm_download: { type: 'boolean', description: 'Must be exactly true' },
        owner_confirmed_free: { type: 'boolean', description: 'Must be exactly true. The owner has confirmed on the official page that this individual pack is free and licensed for this project.' },
        price_confirmation: { type: 'string', description: 'What the owner saw on the official page regarding price, e.g. "Free — no price shown on the pack page". Recorded verbatim in the manifest.' },
        source_page: { type: 'string', description: 'Official pack page URL for provenance' },
        licence: { type: 'string', description: 'Licence statement as shown on the pack page (default CC0)' },
        max_bytes: { type: 'integer', description: 'Single-file cap (default/cannot exceed 100 MiB)' },
        overwrite: { type: 'boolean' },
        intended_use: { type: 'string' },
        project_root: { type: 'string' },
      },
    },
  },
  {
    name: 'kenney_record_license',
    description: 'Write a licence/provenance record for a Kenney pack without downloading (for packs obtained manually).',
    inputSchema: {
      type: 'object',
      required: ['pack_name', 'page_url'],
      properties: {
        pack_name: { type: 'string' },
        page_url: { type: 'string', description: 'Official pack page URL' },
        licence: { type: 'string', description: 'Licence text as stated on the page (default "CC0 1.0 Universal")' },
        download_url: { type: 'string' },
        notes: { type: 'string' },
        local_path: { type: 'string', description: 'Where the pack was placed, if already imported' },
        project_root: { type: 'string' },
      },
    },
  },
];

/* -------------------------------------------------------------- tool impls */
async function tSearch(args) {
  const q = (args.query || '').trim();
  const cat = (args.category || '').trim();
  return {
    provider: 'kenney',
    status: 'catalogue_discovery_only',
    catalogue_url: CATALOGUE_URL,
    licence_url: LICENCE_URL,
    robots_url: ROBOTS_URL,
    browsing_hint: [q && `search term: ${q}`, cat && `category: ${cat}`].filter(Boolean).join(', ') || 'browse all free packs',
    how_to_use: [
      '1. Open ' + CATALOGUE_URL + ' in a browser and use the site search/filters.',
      '2. Pick a FREE pack (do not buy the All-in-1 bundle automatically).',
      '3. Note the official pack page URL and the official download link.',
      '4. Call kenney_get_pack_details to record it, then kenney_download_pack with confirm_download=true.',
    ],
    limitation: ROBOTS_NOTE,
    results: [],
  };
}

async function tGetPackDetails(args) {
  const url = String(args.page_url || '').trim();
  if (!url) throw fail('page_url is required');
  const parsed = assertKenneyUrl(url, 'page_url');
  if (args.download_url) assertKenneyUrl(args.download_url, 'download_url');

  return {
    provider: 'kenney',
    status: 'manual_verification_required',
    source_page: parsed.href,
    fetched: false,
    reason: ROBOTS_NOTE,
    owner_supplied: {
      title: args.title || null,
      licence: args.licence || null,
      download_url: args.download_url || null,
      format: args.format || null,
      notes: args.notes || null,
    },
    checklist_before_download: [
      'Confirm the pack is free (no price, no account requirement).',
      'Confirm the licence statement on the page says CC0 / public domain.',
      'Confirm the download link host is kenney.nl.',
      'Confirm the file size is reasonable for a mobile Godot project.',
    ],
    next_step: 'Call kenney_download_pack with the official download_url and confirm_download=true.',
  };
}

async function tGetDownloadLink(args) {
  const url = String(args.page_url || '').trim();
  if (!url) throw fail('page_url is required');
  const parsed = assertKenneyUrl(url, 'page_url');
  return {
    provider: 'kenney',
    status: 'manual_official_link_handoff_required',
    page_url: parsed.href,
    automated_extraction: false,
    reason: ROBOTS_NOTE,
    instructions: [
      'Open the pack page in a browser.',
      'Click the official Download button for the FREE pack.',
      'Copy the final download URL (it must be on kenney.nl).',
      'Pass that URL to kenney_download_pack together with confirm_download=true.',
    ],
    refused_because: [
      'The plugin will not guess, construct or scrape download URLs.',
      'It will not bypass redirects, authentication, CAPTCHAs or rate limits.',
      'It will never purchase the paid All-in-1 bundle.',
    ],
  };
}

async function tDownloadPack(args) {
  if (args.confirm_download !== true) {
    throw fail('download not confirmed: pass confirm_download=true after the owner approved this specific free pack');
  }
  // Kenney cannot be price-verified automatically (no API, robots.txt blocks /assets/).
  // The owner must state what the official page said, and that statement is recorded.
  if (args.owner_confirmed_free !== true) {
    throw fail('owner_confirmed_free must be true: the owner must confirm on the official page that this individual pack is free and licensed for this project. This connector cannot verify price automatically.');
  }
  if (!args.price_confirmation || typeof args.price_confirmation !== 'string' || !args.price_confirmation.trim()) {
    throw fail('price_confirmation is required: record what the official page stated about price (e.g. "Free — no price shown").');
  }
  const url = String(args.download_url || '').trim();
  const name = String(args.pack_name || '').trim();
  if (!url || !name) throw fail('download_url and pack_name are required');
  if (/all[-_ ]?in[-_ ]?1/i.test(name) || /all[-_ ]?in[-_ ]?1/i.test(url)) {
    throw fail('refused: the paid All-in-1 bundle is never downloaded automatically. Use an individual free pack, or obtain owner authorisation.');
  }

  const maxBytes = toInt(args.max_bytes, DEFAULT_MAX_BYTES, 1024, DEFAULT_MAX_BYTES);
  const root = projectRoot(args.project_root);
  const abs = await resolveDestination(root, args.destination);
  const result = await downloadFile(url, abs, {
    maxBytes,
    expectedKind: expectedKindForExt(path.extname(String(args.destination || '')).replace('.', '') || 'zip'),
    hashAlgo: 'sha256',
    overwrite: args.overwrite === true,
    root,
  });

  const rel = path.relative(root, abs);
  const manifestPath = await recordManifest(root, {
    provider: 'kenney',
    pack_name: name,
    asset_id: name.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
    source_page: args.source_page || null,
    download_url: result.finalUrl,
    retrieved_utc: new Date().toISOString(),
    license: args.licence || 'CC0 1.0 Universal (verify the licence file inside the pack)',
    attribution: 'Not required under CC0; credit optional. Never use the Kenney logo as the game logo.',
    bytes: result.bytes,
    sha256: result.sha256,
    checksum_type: 'locally_calculated_sha256',
    provider_published_hash: null,
    hash_verified: false,
    hash_note: 'Kenney publishes no per-file hashes. This SHA-256 is locally calculated integrity/provenance data, NOT a provider-verified checksum.',
    owner_confirmed_free: true,
    price_confirmation: args.price_confirmation,
    local_path: rel,
    import_status: 'pending',
    acquisition_mode: 'owner_supplied_official_link',
    intended_use: args.intended_use || 'unspecified',
  });

  return {
    provider: 'kenney', ok: true, pack_name: name, local_path: rel,
    bytes: result.bytes, sha256: result.sha256, manifest: manifestPath,
    next: 'Preserve the licence/readme files inside the pack, then review the art style before import.',
    run_bytes_used: runBytes, run_cap_bytes: RUN_CAP_BYTES,
  };
}

async function tRecordLicense(args) {
  const name = String(args.pack_name || '').trim();
  const page = String(args.page_url || '').trim();
  if (!name || !page) throw fail('pack_name and page_url are required');
  const parsed = assertKenneyUrl(page, 'page_url');

  const root = projectRoot(args.project_root);
  const manifestPath = await recordManifest(root, {
    provider: 'kenney',
    pack_name: name,
    asset_id: name.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
    source_page: parsed.href,
    download_url: args.download_url || null,
    retrieved_utc: new Date().toISOString(),
    license: args.licence || 'CC0 1.0 Universal',
    attribution: 'Not required under CC0; optional credit. Kenney logo must not be used as the game logo.',
    local_path: args.local_path || null,
    hash_verified: false,
    acquisition_mode: 'manual_record',
    import_status: args.local_path ? 'imported_manually' : 'pending',
    notes: args.notes || null,
    intended_use: 'unspecified',
  });

  return {
    provider: 'kenney', ok: true, recorded: name, manifest: manifestPath,
    notice: 'CC0 assets. Keep the pack licence/readme files with the assets; do not relicense them.',
  };
}

/* ------------------------------------------------------------ MCP dispatch */
const handlers = {
  kenney_search_packs: tSearch,
  kenney_get_pack_details: tGetPackDetails,
  kenney_get_download_link: tGetDownloadLink,
  kenney_download_pack: tDownloadPack,
  kenney_record_license: tRecordLicense,
};

const SUPPORTED_PROTOCOLS = ['2024-11-05', '2025-03-26', '2025-06-18'];

function reply(out) { process.stdout.write(JSON.stringify(out) + '\n'); }

async function handleLine(line) {
  let msg;
  try { msg = JSON.parse(line); }
  catch { reply({ jsonrpc: '2.0', id: null, error: { code: -32700, message: 'Parse error' } }); return; }

  const { id, method, params } = msg || {};
  const isNotification = id === undefined || id === null;
  const send = (result) => { if (!isNotification) reply({ jsonrpc: '2.0', id, result }); };
  const sendErr = (code, message) => { if (!isNotification) reply({ jsonrpc: '2.0', id, error: { code, message } }); };

  try {
    switch (method) {
      case 'initialize': {
        const asked = params && params.protocolVersion;
        const version = SUPPORTED_PROTOCOLS.includes(asked) ? asked : '2024-11-05';
        send({
          protocolVersion: version,
          capabilities: { tools: { listChanged: false } },
          serverInfo: { name: SERVER_NAME, version: SERVER_VERSION },
          instructions: 'Kenney official-catalogue discovery and licence recording. No public API exists; downloads require an owner-supplied official link.',
        });
        return;
      }
      case 'notifications/initialized':
      case 'initialized':
        return;
      case 'ping':
        send({});
        return;
      case 'tools/list':
        send({ tools });
        return;
      case 'tools/call': {
        const name = params && params.name;
        const args = (params && params.arguments) || {};
        const fn = handlers[name];
        if (!fn) return sendErr(-32602, `unknown tool: ${name}`);
        const out = await fn(args);
        send({ content: [{ type: 'text', text: JSON.stringify(out, null, 2) }], isError: false });
        return;
      }
      default:
        return sendErr(-32601, `method not found: ${method}`);
    }
  } catch (err) {
    const message = err && err.message ? err.message : String(err);
    log('ERROR', message);
    if (!isNotification) {
      reply({
        jsonrpc: '2.0', id,
        result: { content: [{ type: 'text', text: JSON.stringify({ ok: false, error: message }, null, 2) }], isError: true },
      });
    }
  }
}

function main() {
  let buf = '';
  process.stdin.setEncoding('utf8');
  process.stdin.on('data', (chunk) => {
    buf += chunk;
    let nl;
    while ((nl = buf.indexOf('\n')) >= 0) {
      const line = buf.slice(0, nl);
      buf = buf.slice(nl + 1);
      if (line.trim()) handleLine(line).catch((e) => log('dispatch failed', e && e.message));
    }
  });
  process.stdin.on('end', () => process.exit(0));
  process.stderr.write(`[kenney] ${SERVER_NAME} v${SERVER_VERSION} ready on stdio\n`);
}

module.exports = {
  _internals: {
    validateTarget, fetchWithRedirects, sniffMagic, expectedKindForExt,
    resolveDestination, verifyParentStillContained, downloadFile,
    recordManifest, projectRoot, findRootFrom, insideDir, assertKenneyUrl,
  },
};

if (require.main === module) main();
