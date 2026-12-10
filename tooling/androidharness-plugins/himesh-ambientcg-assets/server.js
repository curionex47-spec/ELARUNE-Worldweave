#!/usr/bin/env node
/*
 * himesh-ambientcg-assets — MCP server (stdio, JSON-RPC 2.0, newline-delimited).
 *
 * Self-contained: Node built-ins + global fetch only. No npm dependencies.
 * Docs: https://docs.ambientcg.com/api/v3/
 *
 * Verified live behaviour (2026-12-10):
 *   GET /api/v3/assets?q=&type=&sort=&limit=&offset=&include=title,tags,previews,downloads
 *     -> { totalResults, nextPageHttp, currentPageHttp, previousPageHttp, assets: [...] }
 *   GET /api/v3/assets?id=Wood099&include=title,tags,previews,downloads
 *   GET /api/v3/categories  -> [ { id, title, type, numberOfAssets } ]
 *   GET /api/v3/collections -> { "0": {...}, ... } (object, not array)
 *   Download URLs live on ambientcg.com and look like /get?file=Wood099_1K-JPG.zip
 *   `include` accepts only: title, tags, previews, downloads (comma-joined).
 */
'use strict';

const fs = require('fs');
const fsp = fs.promises;
const path = require('path');
const crypto = require('crypto');

const SERVER_NAME = 'himesh-ambientcg-assets';
const SERVER_VERSION = '1.0.0';
const PROVIDER = 'ambientcg';
const API = 'https://ambientCG.com/api/v3';
const UA = 'HimeshLaraAssetConnector/1.0 (AndroidHarness plugin; Godot asset pipeline)';
const ALLOWED_DOWNLOAD_HOSTS = ['ambientcg.com', 'www.ambientcg.com'];
// Verified 2026-12-10: https://ambientcg.com/get?file=... issues a single 302 to this
// host, which serves application/zip directly. It is permitted ONLY as a redirect
// target — never as an initial download URL.
const REDIRECT_DOWNLOAD_HOSTS = [...ALLOWED_DOWNLOAD_HOSTS, 'acg-download.struffelproductions.com'];
const DEFAULT_MAX_BYTES = 100 * 1024 * 1024;
const RUN_CAP_BYTES = 250 * 1024 * 1024;
const PROJECT_MARKER = 'project.godot';

const VALID_INCLUDES = ['title', 'tags', 'previews', 'downloads'];

let runBytes = 0;
const cache = new Map();

function log(...a) { process.stderr.write('[ambientcg] ' + a.join(' ') + '\n'); }
function fail(msg) { const e = new Error(msg); e.tool = true; return e; }

async function fetchJson(url, { timeout = 45000, cacheTtl = 0 } = {}) {
  if (cacheTtl > 0) {
    const hit = cache.get(url);
    if (hit && Date.now() - hit.at < cacheTtl) return hit.data;
  }
  const res = await fetch(url, {
    headers: { 'User-Agent': UA, Accept: 'application/json' },
    signal: AbortSignal.timeout(timeout),
  });
  const text = await res.text();
  if (!res.ok) throw fail(`ambientCG API ${res.status} ${res.statusText}${text ? ' — ' + text.slice(0, 200) : ''}`);
  let data;
  try { data = JSON.parse(text); } catch { throw fail('ambientCG returned non-JSON'); }
  if (cacheTtl > 0) cache.set(url, { at: Date.now(), data });
  return data;
}

function toInt(v, dflt, min, max) {
  const n = typeof v === 'number' ? v : Number.parseInt(v, 10);
  if (!Number.isFinite(n)) return dflt;
  return Math.min(max, Math.max(min, Math.trunc(n)));
}

function asArray(x) {
  if (Array.isArray(x)) return x;
  if (x && typeof x === 'object') return Object.values(x);
  return [];
}

/* ------------------------------------------------- project root discovery */
const ROOT_ENV = 'AMBIENTCG_PROJECT_ROOT';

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

function validateTarget(rawUrl, base, hosts) {
  const allowed = hosts || ALLOWED_DOWNLOAD_HOSTS;
  let u;
  try { u = base ? new URL(rawUrl, base) : new URL(rawUrl); }
  catch { throw fail('malformed URL: ' + String(rawUrl).slice(0, 120)); }
  if (u.protocol !== 'https:') throw fail('only https URLs are allowed (got ' + u.protocol + ')');
  if (u.username || u.password) throw fail('URLs with embedded credentials are rejected');
  if (!allowed.includes(u.hostname)) {
    throw fail('host not allowed: ' + u.hostname + '. Allowed: ' + allowed.join(', '));
  }
  return u.href;
}

async function fetchWithRedirects(url, opts = {}) {
  const fetchImpl = opts.fetchImpl || fetch;
  const timeout = opts.timeout || 180000;
  let current = validateTarget(url, null, ALLOWED_DOWNLOAD_HOSTS);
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
    const next = validateTarget(location, current, REDIRECT_DOWNLOAD_HOSTS);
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

async function downloadFile(url, absDest, opts) {
  const { maxBytes, expectedMd5, expectedKind, hashAlgo = 'sha256', overwrite, root, fetchImpl } = opts;

  if (!Number.isInteger(maxBytes) || maxBytes < 1) throw fail('max_bytes must be a positive integer');
  if (maxBytes > DEFAULT_MAX_BYTES) {
    throw fail(`max_bytes ${maxBytes} exceeds the 100 MiB plugin ceiling; rejected, not clamped`);
  }
  if (!overwrite && fs.existsSync(absDest)) throw fail('destination already exists; pass overwrite=true');
  if (runBytes >= RUN_CAP_BYTES) throw fail('per-run 250 MiB cap reached; restart the server to reset');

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
    if (expectedMd5 && String(expectedMd5).toLowerCase() !== digest) {
      throw fail('hash mismatch; file discarded');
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

/* ---------------------------------------------------------------- helpers */
async function queryAssets({ q, type, sort, limit, offset, includes }) {
  const p = new URLSearchParams();
  if (q) p.set('q', q);
  if (type) p.set('type', type);
  if (sort) p.set('sort', sort);
  p.set('limit', String(limit));
  p.set('offset', String(offset));
  const inc = (includes || []).filter((i) => VALID_INCLUDES.includes(i));
  if (inc.length) p.set('include', inc.join(','));
  const url = `${API}/assets?${p.toString()}`;
  const data = await fetchJson(url, { cacheTtl: 120000 });
  return { data, url };
}

async function findAssetDownloads(assetId) {
  const p = new URLSearchParams();
  p.set('id', assetId);
  p.set('include', 'downloads');
  const url = `${API}/assets?${p.toString()}`;
  const data = await fetchJson(url);
  const arr = asArray(data.assets);
  const hit = arr.find((a) => String(a.id).toLowerCase() === assetId.toLowerCase());
  if (!hit) throw fail(`no ambientCG asset with id "${assetId}"`);
  return hit;
}

/* ------------------------------------------------------------------ tools */
const tools = [
  {
    name: 'ambientcg_search_assets',
    description: 'Search the official ambientCG catalogue (CC0 PBR materials, HDRIs, decals, 3D models). Read-only.',
    inputSchema: {
      type: 'object',
      properties: {
        q: { type: 'string', description: 'Search text, e.g. "wood", "moss", "roof"' },
        type: { type: 'string', description: 'material | hdri | substance | decal | atlas | 3d-model | plain-image | brush | terrain | hdri-element' },
        sort: { type: 'string', description: 'Sort order accepted by the API, e.g. "Latest"' },
        limit: { type: 'integer', description: 'Max results (default 10, max 50)' },
        offset: { type: 'integer', description: 'Pagination offset (default 0)' },
        include_downloads: { type: 'boolean', description: 'Also return download variants (larger response)' },
        include_previews: { type: 'boolean', description: 'Also return preview image data' },
      },
    },
  },
  {
    name: 'ambientcg_get_asset',
    description: 'Get official ambientCG metadata for one asset id (title, tags, previews, downloads). Read-only.',
    inputSchema: {
      type: 'object',
      required: ['asset_id'],
      properties: { asset_id: { type: 'string', description: 'Exact asset id, e.g. "Wood099"' } },
    },
  },
  {
    name: 'ambientcg_get_download_options',
    description: 'List official downloadable variants for one asset (resolution/format, size, official URL). Does not download.',
    inputSchema: {
      type: 'object',
      required: ['asset_id'],
      properties: {
        asset_id: { type: 'string' },
        resolution: { type: 'string', description: 'Optional filter, e.g. "1K", "2K"' },
        format: { type: 'string', description: 'Optional filter, e.g. "JPG", "PNG"' },
      },
    },
  },
  {
    name: 'ambientcg_download_asset',
    description: 'Download one exact ambientCG variant into assets/external/ambientcg/. Requires confirm_download=true. Size-capped, atomic, manifest-recorded.',
    inputSchema: {
      type: 'object',
      required: ['asset_id', 'attributes', 'destination', 'confirm_download'],
      properties: {
        asset_id: { type: 'string' },
        attributes: { type: 'string', description: 'Exact variant label from get_download_options, e.g. "1K-JPG"' },
        destination: { type: 'string', description: 'Relative path inside assets/external/ambientcg/' },
        confirm_download: { type: 'boolean', description: 'Must be exactly true' },
        max_bytes: { type: 'integer', description: 'Single-file cap (default/cannot exceed 100 MiB)' },
        overwrite: { type: 'boolean' },
        intended_use: { type: 'string' },
        project_root: { type: 'string' },
      },
    },
  },
  {
    name: 'ambientcg_list_categories',
    description: 'List official ambientCG categories. Read-only.',
    inputSchema: { type: 'object', properties: {} },
  },
  {
    name: 'ambientcg_list_collections',
    description: 'List official ambientCG collections. Read-only.',
    inputSchema: {
      type: 'object',
      properties: { limit: { type: 'integer', description: 'Max collections to return (default 25, max 100)' } },
    },
  },
];

/* -------------------------------------------------------------- tool impls */
async function tSearch(args) {
  const includes = ['title', 'tags'];
  if (args.include_downloads === true) includes.push('downloads');
  if (args.include_previews === true) includes.push('previews');

  const { data, url } = await queryAssets({
    q: args.q, type: args.type, sort: args.sort,
    limit: toInt(args.limit, 10, 1, 50),
    offset: toInt(args.offset, 0, 0, 100000),
    includes,
  });

  const assets = asArray(data.assets).map((a) => ({
    id: a.id,
    title: a.title || a.id,
    tags: a.tags || [],
    type: args.type || 'material',
    previews: args.include_previews === true ? a.previews : undefined,
    downloads: args.include_downloads === true && Array.isArray(a.downloads)
      ? a.downloads.map((d) => ({ attributes: d.attributes, extension: d.extension, size: d.size, url: d.url }))
      : undefined,
    source_page: `https://ambientcg.com/view?id=${encodeURIComponent(a.id)}`,
    license: 'CC0 (verify the asset page)',
  }));

  return {
    provider: 'ambientcg',
    query_url: url,
    total_results: data.totalResults ?? null,
    returned: assets.length,
    next_page: data.nextPageHttp || null,
    assets,
  };
}

async function tGetAsset(args) {
  const id = String(args.asset_id || '').trim();
  if (!id) throw fail('asset_id is required');
  const p = new URLSearchParams();
  p.set('id', id);
  p.set('include', 'title,tags,previews,downloads');
  const url = `${API}/assets?${p.toString()}`;
  const data = await fetchJson(url);
  const a = asArray(data.assets).find((x) => String(x.id).toLowerCase() === id.toLowerCase());
  if (!a) throw fail(`no ambientCG asset with id "${id}"`);
  return {
    provider: 'ambientcg',
    query_url: url,
    asset: { ...a, source_page: `https://ambientcg.com/view?id=${encodeURIComponent(a.id)}` },
  };
}

async function tGetDownloadOptions(args) {
  const id = String(args.asset_id || '').trim();
  if (!id) throw fail('asset_id is required');
  const hit = await findAssetDownloads(id);
  let variants = Array.isArray(hit.downloads) ? hit.downloads.slice() : [];
  if (!variants.length) throw fail('this asset exposes no download variants in the public API');
  if (args.resolution) variants = variants.filter((v) => String(v.attributes).toUpperCase().includes(String(args.resolution).toUpperCase()));
  if (args.format) variants = variants.filter((v) => String(v.attributes).toUpperCase().includes(String(args.format).toUpperCase()));
  if (!variants.length) throw fail('no variants matched those filters');
  return {
    provider: 'ambientcg',
    asset_id: id,
    variant_count: variants.length,
    guidance: 'Prefer 1K or 2K for a mobile Godot project; download only the map set you need. Grayscale maps must be assigned to the correct channel.',
    variants: variants.map((v) => ({ attributes: v.attributes, extension: v.extension, size: v.size, url: v.url })),
  };
}

async function tDownloadAsset(args) {
  if (args.confirm_download !== true) {
    throw fail('download not confirmed: pass confirm_download=true after the owner approved this specific file');
  }
  const id = String(args.asset_id || '').trim();
  const attributes = String(args.attributes || '').trim();
  if (!id || !attributes) throw fail('asset_id and attributes are required');

  const hit = await findAssetDownloads(id);
  const variants = Array.isArray(hit.downloads) ? hit.downloads : [];
  const variant = variants.find((v) => String(v.attributes).toUpperCase() === attributes.toUpperCase());
  if (!variant || !variant.url) throw fail('exact variant not found; call ambientcg_get_download_options first');

  const maxBytes = toInt(args.max_bytes, DEFAULT_MAX_BYTES, 1024, DEFAULT_MAX_BYTES);
  const root = projectRoot(args.project_root);
  const abs = await resolveDestination(root, args.destination);
  const result = await downloadFile(variant.url, abs, {
    maxBytes,
    expectedMd5: null,
    expectedKind: expectedKindForExt(variant.extension || 'zip'),
    hashAlgo: 'sha256',
    overwrite: args.overwrite === true,
    root,
  });

  const rel = path.relative(root, abs);
  const manifestPath = await recordManifest(root, {
    provider: 'ambientcg',
    asset_id: id,
    display_name: id,
    variant_attributes: variant.attributes,
    extension: variant.extension,
    source_page: `https://ambientcg.com/view?id=${encodeURIComponent(id)}`,
    api_reference: `${API}/assets?id=${encodeURIComponent(id)}&include=downloads`,
    download_url: variant.url,
    retrieved_utc: new Date().toISOString(),
    license: 'CC0 — verify https://ambientcg.com/license before shipping',
    attribution: 'Not required under CC0; keep the licence record with the asset.',
    bytes: result.bytes,
    sha256: result.sha256,
    checksum_type: 'locally_calculated_sha256',
    provider_published_hash: null,
    hash_verified: false,
    hash_note: 'ambientCG public API does not publish per-file hashes. This SHA-256 is locally calculated integrity/provenance data, NOT a provider-verified checksum.',
    local_path: rel,
    import_status: 'pending',
    intended_use: args.intended_use || 'unspecified',
  });

  return {
    provider: 'ambientcg', ok: true, asset_id: id, variant: attributes,
    local_path: rel, bytes: result.bytes, sha256: result.sha256,
    hash_verified: false, manifest: manifestPath,
    run_bytes_used: runBytes, run_cap_bytes: RUN_CAP_BYTES,
  };
}

async function tListCategories() {
  const data = await fetchJson(`${API}/categories`, { cacheTtl: 600000 });
  const list = asArray(data).map((c) => ({ id: c.id, title: c.title, type: c.type, numberOfAssets: c.numberOfAssets }));
  list.sort((a, b) => String(a.id).localeCompare(String(b.id)));
  return { provider: 'ambientcg', count: list.length, categories: list };
}

async function tListCollections(args) {
  const data = await fetchJson(`${API}/collections`, { cacheTtl: 600000 });
  let list = asArray(data).map((c) => ({ id: c.id, title: c.title, numberOfAssets: c.numberOfAssets }));
  const limit = toInt(args.limit, 25, 1, 100);
  const total = list.length;
  list = list.slice(0, limit);
  return { provider: 'ambientcg', total, returned: list.length, collections: list };
}

/* ------------------------------------------------------------ MCP dispatch */
const handlers = {
  ambientcg_search_assets: tSearch,
  ambientcg_get_asset: tGetAsset,
  ambientcg_get_download_options: tGetDownloadOptions,
  ambientcg_download_asset: tDownloadAsset,
  ambientcg_list_categories: tListCategories,
  ambientcg_list_collections: tListCollections,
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
          instructions: 'Read-only ambientCG catalogue access plus confirmed, size-capped downloads into assets/external/ambientcg/.',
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
  process.stderr.write(`[ambientcg] ${SERVER_NAME} v${SERVER_VERSION} ready on stdio\n`);
}

module.exports = {
  _internals: {
    validateTarget, fetchWithRedirects, sniffMagic, expectedKindForExt,
    resolveDestination, verifyParentStillContained, downloadFile,
    recordManifest, projectRoot, findRootFrom, insideDir,
  },
};

if (require.main === module) main();
