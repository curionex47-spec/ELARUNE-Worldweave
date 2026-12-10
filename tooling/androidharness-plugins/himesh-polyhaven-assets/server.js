#!/usr/bin/env node
/*
 * himesh-polyhaven-assets — MCP server (stdio, JSON-RPC 2.0, newline-delimited).
 *
 * Self-contained: Node built-ins + global fetch only. No npm dependencies.
 * All diagnostics go to stderr. stdout carries MCP messages only.
 *
 * API: https://api.polyhaven.com  (public, no key required)
 * Terms: https://polyhaven.com/our-api  — requires a unique descriptive
 * User-Agent and a "Powered by Poly Haven" credit in products using the API.
 */
'use strict';

const fs = require('fs');
const fsp = fs.promises;
const path = require('path');
const crypto = require('crypto');

const SERVER_NAME = 'himesh-polyhaven-assets';
const SERVER_VERSION = '1.0.0';
const PROVIDER = 'polyhaven';
const API = 'https://api.polyhaven.com';
const UA = 'HimeshLaraAssetConnector/1.0 (AndroidHarness plugin; Godot asset pipeline)';
const ALLOWED_DOWNLOAD_HOSTS = ['dl.polyhaven.org', 'polyhaven.com', 'www.polyhaven.com'];
const DEFAULT_MAX_BYTES = 100 * 1024 * 1024;   // 100 MiB single file
const RUN_CAP_BYTES = 250 * 1024 * 1024;       // 250 MiB per server process
const PROJECT_MARKER = 'project.godot';

let runBytes = 0;
const cache = new Map();

/* ---------------------------------------------------------------- logging */
function log(...a) { process.stderr.write('[polyhaven] ' + a.join(' ') + '\n'); }

/* ------------------------------------------------------------------ utils */
function fail(msg) { const e = new Error(msg); e.tool = true; return e; }

async function fetchJson(url, { timeout = 45000, cacheTtl = 0 } = {}) {
  const key = url;
  if (cacheTtl > 0) {
    const hit = cache.get(key);
    if (hit && Date.now() - hit.at < cacheTtl) return hit.data;
  }
  const res = await fetch(url, {
    headers: { 'User-Agent': UA, Accept: 'application/json' },
    signal: AbortSignal.timeout(timeout),
  });
  const text = await res.text();
  if (!res.ok) {
    throw fail(`Poly Haven API ${res.status} ${res.statusText} for ${url}${text ? ' — ' + text.slice(0, 200) : ''}`);
  }
  let data;
  try { data = JSON.parse(text); } catch { throw fail('Poly Haven returned non-JSON for ' + url); }
  if (cacheTtl > 0) cache.set(key, { at: Date.now(), data });
  return data;
}

function toInt(v, dflt, min, max) {
  const n = typeof v === 'number' ? v : Number.parseInt(v, 10);
  if (!Number.isFinite(n)) return dflt;
  return Math.min(max, Math.max(min, Math.trunc(n)));
}

/* ------------------------------------------------- project root discovery */
const ROOT_ENV = 'POLYHAVEN_PROJECT_ROOT';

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
  const candidates = [
    explicit,
    process.env[ROOT_ENV],
    process.env.HARNESS_WORKSPACE,
    process.env.HARNESS_PROJECT_ROOT,
    process.cwd(),
    __dirname,
  ];
  for (const c of candidates) {
    if (!c || typeof c !== 'string') continue;
    const r = findRootFrom(c);
    if (r) return r;
  }
  throw fail('Could not locate the Godot project root (no project.godot found). ' +
    'Set the ' + ROOT_ENV + ' environment variable to the absolute project path, ' +
    'or pass project_root explicitly.');
}

/* -------------------------------------------------- destination containment */
function insideDir(parent, child) {
  return child === parent || child.startsWith(parent + path.sep);
}

async function resolveDestination(root, relative) {
  if (typeof relative !== 'string' || !relative.trim()) {
    throw fail('destination is required (relative path, e.g. "textures/wood/oak_1k_diffuse.jpg")');
  }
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
  if (!insideDir(baseReal, abs)) {
    throw fail('destination escapes the allowed folder (path traversal rejected)');
  }

  let probe = path.dirname(abs);
  while (!fs.existsSync(probe) && probe !== path.dirname(probe)) probe = path.dirname(probe);
  const probeReal = fs.realpathSync(probe);
  if (!insideDir(baseReal, probeReal)) {
    throw fail('destination resolves outside the allowed folder via a symlink (rejected)');
  }
  return abs;
}

// Re-checked immediately before the rename, closing the TOCTOU window.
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

// Manual redirect handling: every hop is validated BEFORE the next request.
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

/* ---------------------------------------------------------- content sniffing */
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

/* --------------------------------------------------------------- download */
async function downloadFile(url, absDest, opts) {
  const { maxBytes, expectedMd5, expectedKind, hashAlgo = 'md5', overwrite, root, fetchImpl } = opts;

  if (!Number.isInteger(maxBytes) || maxBytes < 1) throw fail('max_bytes must be a positive integer');
  if (maxBytes > DEFAULT_MAX_BYTES) {
    throw fail(`max_bytes ${maxBytes} exceeds the plugin ceiling of ${DEFAULT_MAX_BYTES} bytes (100 MiB); rejected, not clamped`);
  }
  if (!overwrite && fs.existsSync(absDest)) {
    throw fail('destination already exists; pass overwrite=true to replace it');
  }
  if (runBytes >= RUN_CAP_BYTES) {
    throw fail('per-run download cap (250 MiB) reached; restart the server to reset');
  }

  log('GET', url);
  const { res, finalUrl, chain } = await fetchWithRedirects(url, { fetchImpl });
  if (!res.ok) throw fail(`download failed: HTTP ${res.status} ${res.statusText}`);

  const ctype = (res.headers.get('content-type') || '').toLowerCase();
  if (ctype.startsWith('text/html') || ctype.includes('json')) {
    throw fail('refused: server returned ' + (ctype || 'an error page') + ' instead of a binary asset');
  }

  const clRaw = res.headers.get('content-length');
  let declared = null;
  if (clRaw !== null && clRaw !== undefined) {
    const n = Number(clRaw);
    if (Number.isFinite(n) && n >= 0) declared = n;
  }
  if (declared !== null && declared > maxBytes) {
    throw fail(`file is ${declared} bytes, above max_bytes ${maxBytes}`);
  }
  if (declared !== null && runBytes + declared > RUN_CAP_BYTES) {
    throw fail('file would exceed the per-run 250 MiB cap');
  }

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
        if (written > maxBytes) throw fail(`aborted: streamed file exceeded max_bytes (${maxBytes})`);
        if (runBytes + written > RUN_CAP_BYTES) throw fail('aborted: per-run 250 MiB cap exceeded');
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
    if (expectedMd5 && String(expectedMd5).toLowerCase() !== digest) {
      throw fail(`hash mismatch: expected ${expectedMd5}, got ${digest}. File discarded.`);
    }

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
      verified: !!expectedMd5,
      kind,
      redirects: chain.length,
      finalUrl,
    };
  } catch (err) {
    await fsp.unlink(part).catch(() => {});
    throw err;
  }
}

/* --------------------------------------------------------------- manifest */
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

/* ------------------------------------------------------------- API helpers */
const TYPE_ALIASES = {
  hdri: 'hdris', hdris: 'hdris', texture: 'textures', textures: 'textures',
  model: 'models', models: 'models',
};

function normaliseType(t) {
  if (!t) return null;
  const k = String(t).toLowerCase().trim();
  return TYPE_ALIASES[k] || null;
}

function assetSummary(id, a) {
  return {
    id,
    name: a.name || id,
    type: a.type,
    categories: a.categories || [],
    tags: a.tags || [],
    authors: a.authors ? Object.keys(a.authors) : [],
    dimensions: a.dimensions || null,
    max_resolution: a.max_resolution || null,
    thumbnail_url: a.thumbnail_url || null,
    description: a.description ? String(a.description).slice(0, 300) : '',
    license: 'CC0 (asset content); API use requires a "Powered by Poly Haven" credit',
  };
}

/* ------------------------------------------------------------------- tools */
const tools = [
  {
    name: 'polyhaven_search_assets',
    description: 'Search the official Poly Haven catalogue (CC0 HDRI, textures, models). Read-only. Returns asset IDs for use with the other tools.',
    inputSchema: {
      type: 'object',
      properties: {
        query: { type: 'string', description: 'Free text matched against id, name, tags, categories and description' },
        type: { type: 'string', enum: ['hdris', 'textures', 'models'], description: 'Asset type (default textures)' },
        category: { type: 'string', description: 'Exact category id, e.g. "wood", "rocks", "vegetation"' },
        include_hdri_only: { type: 'boolean', description: 'Restrict to HDRI assets' },
        limit: { type: 'integer', description: 'Max results (default 10, max 50)' },
        offset: { type: 'integer', description: 'Pagination offset (default 0)' },
      },
    },
  },
  {
    name: 'polyhaven_get_asset',
    description: 'Get complete official metadata for one Poly Haven asset by exact asset ID. Read-only.',
    inputSchema: {
      type: 'object',
      required: ['asset_id'],
      properties: { asset_id: { type: 'string', description: 'Exact asset id, e.g. "aerial_asphalt_01"' } },
    },
  },
  {
    name: 'polyhaven_get_download_options',
    description: 'List every available file variant (kind, resolution, format, size, MD5, official URL) for one asset. Does not download anything.',
    inputSchema: {
      type: 'object',
      required: ['asset_id'],
      properties: {
        asset_id: { type: 'string' },
        file_kind: { type: 'string', description: 'Optional filter, e.g. "Diffuse", "nor_gl", "Rough", "gltf"' },
        resolution: { type: 'string', description: 'Optional filter, e.g. "1k", "2k", "4k"' },
      },
    },
  },
  {
    name: 'polyhaven_download_asset',
    description: 'Download one exact Poly Haven file variant into assets/external/polyhaven/. Requires confirm_download=true. Verifies MD5 when the API supplies one, enforces a size cap and writes a provenance manifest entry.',
    inputSchema: {
      type: 'object',
      required: ['asset_id', 'file_kind', 'resolution', 'format', 'destination', 'confirm_download'],
      properties: {
        asset_id: { type: 'string' },
        file_kind: { type: 'string', description: 'Exact file kind from polyhaven_get_download_options, e.g. "Diffuse"' },
        resolution: { type: 'string', description: 'Exact resolution key, e.g. "1k"' },
        format: { type: 'string', description: 'Exact format key, e.g. "jpg", "png", "gltf"' },
        destination: { type: 'string', description: 'Relative path inside assets/external/polyhaven/' },
        confirm_download: { type: 'boolean', description: 'Must be exactly true to perform a download' },
        max_bytes: { type: 'integer', description: 'Single-file cap (default 104857600; cannot exceed 100 MiB)' },
        overwrite: { type: 'boolean', description: 'Allow replacing an existing file' },
        intended_use: { type: 'string', description: 'Why this asset is wanted, stored in the manifest' },
        project_root: { type: 'string', description: 'Optional absolute project root override' },
      },
    },
  },
  {
    name: 'polyhaven_list_categories',
    description: 'List official Poly Haven categories for a given asset type. Read-only.',
    inputSchema: {
      type: 'object',
      properties: { type: { type: 'string', enum: ['hdris', 'textures', 'models'], description: 'Default textures' } },
    },
  },
];

/* -------------------------------------------------------------- tool impls */
async function tSearch(args) {
  const type = normaliseType(args.type) || 'textures';
  const raw = await fetchJson(`${API}/assets?t=${encodeURIComponent(type)}`, { cacheTtl: 300000 });
  const entries = Object.entries(raw || {});
  const q = (args.query || '').toLowerCase().trim();
  const cat = (args.category || '').toLowerCase().trim();

  let hits = [];
  for (const [id, a] of entries) {
    if (args.include_hdri_only === true && type !== 'hdris') continue;
    if (cat) {
      const cats = (a.categories || []).map((c) => String(c).toLowerCase());
      if (!cats.includes(cat)) continue;
    }
    if (q) {
      const hay = [id, a.name || '', (a.tags || []).join(' '), (a.categories || []).join(' '),
        String(a.description || '')].join(' ').toLowerCase();
      if (!hay.includes(q)) continue;
    }
    hits.push(assetSummary(id, a));
  }

  hits.sort((x, y) => (y.name || '').localeCompare(x.name || ''));
  const total = hits.length;
  const limit = toInt(args.limit, 10, 1, 50);
  const offset = toInt(args.offset, 0, 0, 100000);
  const page = hits.slice(offset, offset + limit);

  return {
    provider: 'polyhaven',
    type,
    total_matches: total,
    returned: page.length,
    offset,
    note: 'State the required credit: "Powered by Poly Haven". Assets are CC0.',
    assets: page,
  };
}

async function tGetAsset(args) {
  const id = String(args.asset_id || '').trim();
  if (!id) throw fail('asset_id is required');
  const all = await fetchJson(`${API}/assets`, { cacheTtl: 300000 });
  const a = all[id];
  if (!a) throw fail(`no Poly Haven asset with id "${id}"`);
  const detail = { id, ...a };
  if (detail.thumbnail_url) detail.thumbnail_url = detail.thumbnail_url;
  return { provider: 'polyhaven', asset: detail };
}

async function loadFiles(id) {
  const raw = await fetchJson(`${API}/files/${encodeURIComponent(id)}`);
  if (!raw || typeof raw !== 'object') throw fail('unexpected /files response');
  const out = [];
  for (const [fileKind, resolutions] of Object.entries(raw)) {
    if (!resolutions || typeof resolutions !== 'object') continue;
    for (const [resolution, formats] of Object.entries(resolutions)) {
      if (!formats || typeof formats !== 'object') continue;
      for (const [format, meta] of Object.entries(formats)) {
        if (!meta || typeof meta !== 'object') continue;
        out.push({
          file_kind: fileKind, resolution, format,
          size: meta.size || null, md5: meta.md5 || null, url: meta.url || null,
        });
      }
    }
  }
  const resRank = (r) => { const m = /^(\d+)k$/i.exec(r); return m ? Number(m[1]) : 9999; };
  out.sort((x, y) => resRank(x.resolution) - resRank(y.resolution) ||
    String(x.file_kind).localeCompare(String(y.file_kind)) ||
    String(x.format).localeCompare(String(y.format)));
  return out;
}

async function tGetDownloadOptions(args) {
  const id = String(args.asset_id || '').trim();
  if (!id) throw fail('asset_id is required');
  let files = await loadFiles(id);
  if (args.file_kind) files = files.filter((f) => f.file_kind === args.file_kind);
  if (args.resolution) files = files.filter((f) => f.resolution === args.resolution);
  if (!files.length) throw fail('no file variants matched those filters');
  return {
    provider: 'polyhaven',
    asset_id: id,
    variant_count: files.length,
    guidance: 'Prefer 1k or 2k for a mobile Godot project. Download only the maps the material needs.',
    variants: files,
  };
}

async function tDownloadAsset(args) {
  if (args.confirm_download !== true) {
    throw fail('download not confirmed: pass confirm_download=true after the owner has approved this specific file');
  }
  const id = String(args.asset_id || '').trim();
  const kind = String(args.file_kind || '').trim();
  const resolution = String(args.resolution || '').trim();
  const format = String(args.format || '').trim();
  if (!id || !kind || !resolution || !format) {
    throw fail('asset_id, file_kind, resolution and format are all required');
  }

  const files = await loadFiles(id);
  const variant = files.find((f) => f.file_kind === kind && f.resolution === resolution && f.format === format);
  if (!variant || !variant.url) throw fail('exact variant not found; call polyhaven_get_download_options first');

  const maxBytes = toInt(args.max_bytes, DEFAULT_MAX_BYTES, 1024, DEFAULT_MAX_BYTES);
  const root = projectRoot(args.project_root);
  const abs = await resolveDestination(root, args.destination);

  const result = await downloadFile(variant.url, abs, {
    maxBytes,
    expectedMd5: variant.md5,
    expectedKind: expectedKindForExt(variant.format),
    hashAlgo: 'md5',
    overwrite: args.overwrite === true,
    root,
  });

  const rel = path.relative(root, abs);
  const manifestPath = await recordManifest(root, {
    provider: 'polyhaven',
    asset_id: id,
    display_name: id,
    file_kind: kind,
    resolution,
    format,
    source_page: `https://polyhaven.com/a/${id}`,
    api_reference: `${API}/files/${id}`,
    download_url: variant.url,
    retrieved_utc: new Date().toISOString(),
    license: 'CC0 1.0 Universal (asset content)',
    attribution: 'Optional for assets. Required for the live API: "Powered by Poly Haven".',
    author: 'See polyhaven_get_asset authors field',
    bytes: result.bytes,
    md5_expected: variant.md5,
    md5_actual: result.md5,
    hash_verified: result.verified,
    local_path: rel,
    import_status: 'pending',
    intended_use: args.intended_use || 'unspecified',
  });

  return {
    provider: 'polyhaven',
    ok: true,
    asset_id: id,
    variant: { file_kind: kind, resolution, format },
    local_path: rel,
    bytes: result.bytes,
    md5: result.md5,
    hash_verified: result.verified,
    manifest: manifestPath,
    run_bytes_used: runBytes,
    run_cap_bytes: RUN_CAP_BYTES,
  };
}

async function tListCategories(args) {
  const type = normaliseType(args.type) || 'textures';
  const raw = await fetchJson(`${API}/categories/${encodeURIComponent(type)}`, { cacheTtl: 300000 });
  const list = Object.entries(raw || {}).map(([id, v]) => ({
    id, label: (v && v.name) || id, count: (v && v.asset_count) || null,
  }));
  list.sort((a, b) => String(a.id).localeCompare(String(b.id)));
  return { provider: 'polyhaven', type, count: list.length, categories: list };
}

/* ------------------------------------------------------------ MCP dispatch */
const handlers = {
  polyhaven_search_assets: tSearch,
  polyhaven_get_asset: tGetAsset,
  polyhaven_get_download_options: tGetDownloadOptions,
  polyhaven_download_asset: tDownloadAsset,
  polyhaven_list_categories: tListCategories,
};

const SUPPORTED_PROTOCOLS = ['2024-11-05', '2025-03-26', '2025-06-18'];

function reply(out) {
  process.stdout.write(JSON.stringify(out) + '\n');
}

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
          instructions: 'Read-only Poly Haven catalogue access plus confirmed, size-capped downloads into assets/external/polyhaven/.',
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
  process.stderr.write(`[polyhaven] ${SERVER_NAME} v${SERVER_VERSION} ready on stdio\n`);
}

module.exports = {
  _internals: {
    validateTarget, fetchWithRedirects, sniffMagic, expectedKindForExt,
    resolveDestination, verifyParentStillContained, downloadFile,
    recordManifest, projectRoot, findRootFrom, insideDir,
  },
};

if (require.main === module) main();
