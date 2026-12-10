#!/usr/bin/env node
/*
 * himesh-quaternius-assets — MCP server (stdio, JSON-RPC 2.0, newline-delimited).
 *
 * Self-contained: Node built-ins only. No npm dependencies. No network code at all.
 *
 * PROVIDER FACTS (verified 2026-12-10):
 *   Quaternius publishes stylised 3D model packs at https://quaternius.com/.
 *   No documented public API has been established for this integration.
 *   Therefore this server contains NO fetcher: it never crawls the catalogue,
 *   never calls undocumented endpoints, never enumerates download/CDN URLs and
 *   never downloads on its own.
 *
 *   It is an honest owner-assisted handoff:
 *     - presents the known official pack pages for a human to open
 *     - records owner-observed licence/tier facts and legality confirmations
 *     - records a pack the owner has manually downloaded and placed in the project
 *     - computes a LOCAL SHA-256 and never calls it provider-verified
 *
 * LICENCE POSITION:
 *   Packs may be CC0 or the Quaternius Asset License (QAL). There is no
 *   library-wide licence. The per-pack licence panel and the licence .txt inside
 *   the downloaded pack are the authority. QAL permits use in a finished game but
 *   forbids reselling/redistributing the assets as standalone assets or packs.
 */
'use strict';

const fs = require('fs');
const fsp = fs.promises;
const path = require('path');
const crypto = require('crypto');

const SERVER_NAME = 'himesh-quaternius-assets';
const SERVER_VERSION = '1.0.0';
const PROVIDER = 'quaternius';
const ROOT_ENV = 'QUATERNIUS_PROJECT_ROOT';
const PROJECT_MARKER = 'project.godot';
const MANIFEST_SCHEMA_VERSION = 1;

const CATALOGUE_URL = 'https://quaternius.com/';
const FAQ_URL = 'https://quaternius.com/faq.html';
const LICENCE_URL = 'https://quaternius.com/license.html';
const ALLOWED_HOSTS = ['quaternius.com', 'www.quaternius.com'];

function log(...a) { process.stderr.write('[quaternius] ' + a.join(' ') + '\n'); }
function fail(msg) { const e = new Error(msg); e.tool = true; return e; }

/* -------------------------------------------------------------- known packs */
const KNOWN_PACKS = [
  {
    slug: 'cubeworldkit',
    title: 'Cube World Kit',
    page_url: 'https://quaternius.com/packs/cubeworldkit.html',
    category: 'world',
    contents: '108 models; animated; textured',
    formats: ['FBX', 'OBJ', 'Blend', 'glTF'],
    use_for: 'Modular low-poly world blocks, terrain pieces and props that match the voxel/hybrid look.',
    page_licence_as_seen: 'CC0',
    tier_note: 'Single free download.',
  },
  {
    slug: 'stylizednaturemegakit',
    title: 'Stylized Nature MegaKit',
    page_url: 'https://quaternius.com/packs/stylizednaturemegakit.html',
    category: 'nature',
    contents: '116 nature models; trees, plants, flowers, rocks, bushes',
    formats: ['FBX', 'OBJ', 'Blend', 'glTF'],
    use_for: 'Forest edges, meadows, riverbanks and foliage sets for the countryside map.',
    page_licence_as_seen: 'CC0',
    tier_note: 'Page describes a FREE subset plus additional Source-tier content. Record the exact tier you downloaded.',
  },
  {
    slug: 'ultimatecrops',
    title: 'Ultimate Crops Pack',
    page_url: 'https://quaternius.com/packs/ultimatecrops.html',
    category: 'farming',
    contents: '102 crop models across five growth stages',
    formats: ['FBX', 'OBJ', 'Blend', 'glTF'],
    use_for: 'Farm plots and crop growth stages for the village-survival loop.',
    page_licence_as_seen: 'CC0',
    tier_note: 'Single free download.',
  },
  {
    slug: 'ultimateanimatedanimals',
    title: 'Ultimate Animated Animal Pack',
    page_url: 'https://quaternius.com/packs/ultimateanimatedanimals.html',
    category: 'creatures',
    contents: '12 animals with 12+ animations each',
    formats: ['FBX', 'OBJ', 'Blend', 'glTF'],
    use_for: 'Livestock and wildlife with ready-made locomotion and idle clips.',
    page_licence_as_seen: 'CC0',
    tier_note: 'Single free download.',
  },
  {
    slug: 'medievalvillage',
    title: 'Medieval Village Pack',
    page_url: 'https://quaternius.com/packs/medievalvillage.html',
    category: 'architecture',
    contents: '44 buildings and props',
    formats: ['FBX', 'OBJ', 'Blend', 'glTF'],
    use_for: 'Village houses, shops and street furniture in the Japanese-countryside-inspired settlement.',
    page_licence_as_seen: 'CC0',
    tier_note: 'Single free download.',
  },
];

const LICENCE_REMINDER =
  'There is no library-wide licence. Each pack shows its licence on its details panel and ships a ' +
  'licence .txt inside the download. Check the page and the included file yourself, then pass the exact ' +
  'licence string. Packs may be CC0 or the Quaternius Asset License (QAL); some are free-subset-only.';

/* ------------------------------------------------- project root discovery */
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

/* -------------------------------------------------- destination containment */
function insideDir(parent, child) {
  return child === parent || child.startsWith(parent + path.sep);
}

async function providerBase(root) {
  const rootReal = fs.realpathSync(root);
  const external = path.join(rootReal, 'assets', 'external');
  await fsp.mkdir(path.join(external, PROVIDER), { recursive: true });
  const baseReal = fs.realpathSync(path.join(external, PROVIDER));
  if (!insideDir(rootReal, baseReal)) {
    throw fail('provider folder resolves outside the project root (symlinked parent rejected)');
  }
  return { rootReal, baseReal };
}

async function resolveDestination(root, relative, { mustExist = false } = {}) {
  if (typeof relative !== 'string' || !relative.trim()) throw fail('destination is required');
  if (path.isAbsolute(relative)) throw fail('destination must be relative, not absolute');
  if (relative.includes('\0')) throw fail('invalid destination');

  const { baseReal } = await providerBase(root);

  const abs = path.resolve(baseReal, relative);
  if (!insideDir(baseReal, abs)) throw fail('destination escapes the allowed folder (path traversal rejected)');

  let probe = path.dirname(abs);
  while (!fs.existsSync(probe) && probe !== path.dirname(probe)) probe = path.dirname(probe);
  const probeReal = fs.realpathSync(probe);
  if (!insideDir(baseReal, probeReal)) {
    throw fail('destination resolves outside the allowed folder via a symlink (rejected)');
  }
  if (mustExist && !fs.existsSync(abs)) throw fail('path does not exist: ' + relative);
  return abs;
}

function verifyParentStillContained(root, absDest) {
  const baseReal = fs.realpathSync(path.join(root, 'assets', 'external', PROVIDER));
  const parentReal = fs.realpathSync(path.dirname(absDest));
  if (!insideDir(baseReal, parentReal)) {
    throw fail('destination parent changed to an unapproved location before write (rejected)');
  }
}

/* -------------------------------------------------------------- URL safety */
function assertQuaterniusUrl(raw, label) {
  let u;
  try { u = new URL(String(raw)); }
  catch { throw fail(label + ': malformed URL'); }
  if (u.protocol !== 'https:') throw fail(label + ': only https URLs are allowed');
  if (u.username || u.password) throw fail(label + ': URLs with embedded credentials are rejected');
  if (!ALLOWED_HOSTS.includes(u.hostname)) {
    throw fail(label + ': host not allowed: ' + u.hostname + '. Allowed: ' + ALLOWED_HOSTS.join(', '));
  }
  return u.href;
}

function slugify(s) {
  return String(s || '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '') || 'pack';
}

/* ---------------------------------------------------------------- manifests */
let manifestChain = Promise.resolve();
function withManifestLock(fn) {
  const run = manifestChain.then(fn, fn);
  manifestChain = run.then(() => {}, () => {});
  return run;
}

function manifestFile(root) {
  return path.join(root, 'assets', 'external', PROVIDER, 'manifest.json');
}

function emptyManifest() {
  return { schema_version: MANIFEST_SCHEMA_VERSION, provider: PROVIDER, entries: [] };
}

async function readManifest(root) {
  const file = manifestFile(root);
  let txt;
  try {
    txt = await fsp.readFile(file, 'utf8');
  } catch (e) {
    if (e && e.code === 'ENOENT') return emptyManifest();
    throw fail('cannot read manifest.json: ' + e.message);
  }
  let parsed;
  try { parsed = JSON.parse(txt); }
  catch (e) { throw fail('existing manifest.json is corrupt (' + e.message + '); refusing to overwrite it'); }
  if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
    throw fail('existing manifest.json has an unexpected shape (expected an object with schema_version and entries); refusing to overwrite it');
  }
  if (parsed.schema_version !== MANIFEST_SCHEMA_VERSION) {
    throw fail('manifest.json schema_version ' + parsed.schema_version + ' is not supported by this server (expected ' + MANIFEST_SCHEMA_VERSION + '); refusing to modify it');
  }
  if (!Array.isArray(parsed.entries)) throw fail('manifest.json entries is not an array; refusing to overwrite it');
  return parsed;
}

async function appendManifest(root, entry) {
  return withManifestLock(async () => {
    await fsp.mkdir(path.join(root, 'assets', 'external', PROVIDER), { recursive: true });
    const file = manifestFile(root);
    const doc = await readManifest(root);
    doc.entries.push(entry);
    const tmp = file + '.tmp.' + crypto.randomBytes(8).toString('hex');
    const fh = await fsp.open(tmp, 'wx');
    try {
      await fh.writeFile(JSON.stringify(doc, null, 2) + '\n', 'utf8');
      await fh.sync();
    } finally {
      await fh.close();
    }
    await fsp.rename(tmp, file);
    return path.relative(root, file);
  });
}

const STAGES = ['owner_selected', 'pending_download', 'manually_downloaded',
  'checksum_recorded', 'safely_extracted', 'godot_imported', 'integrated_in_game'];

function checkStage(stage, args) {
  if (!stage) return null;
  if (!STAGES.includes(stage)) throw fail('unknown stage "' + stage + '". Allowed: ' + STAGES.join(', '));
  if (stage === 'godot_imported' && !args.godot_import_evidence) {
    throw fail('stage "godot_imported" requires godot_import_evidence (e.g. the .import file path or Godot console line)');
  }
  if (stage === 'integrated_in_game' && !args.scene_reference) {
    throw fail('stage "integrated_in_game" requires scene_reference (e.g. res://scenes/village.tscn)');
  }
  return stage;
}

async function sha256OfFile(abs) {
  const h = crypto.createHash('sha256');
  const fh = await fsp.open(abs, 'r');
  try {
    const buf = Buffer.alloc(1 << 16);
    for (;;) {
      const { bytesRead } = await fh.read(buf, 0, buf.length, null);
      if (!bytesRead) break;
      h.update(buf.subarray(0, bytesRead));
    }
  } finally {
    await fh.close();
  }
  return h.digest('hex');
}

function packByUrl(u) {
  return KNOWN_PACKS.find((p) => p.page_url === u) || null;
}

/* ------------------------------------------------------------------ tools */
const tools = [
  {
    name: 'quaternius_list_recommended_packs',
    description: 'Return the known official Quaternius pack pages recommended for this project, with what each is useful for. Marks that licence and free/paid tier must be checked on the official page. Makes no network request.',
    inputSchema: {
      type: 'object',
      properties: {
        category: { type: 'string', description: 'Optional filter: world, nature, farming, creatures, architecture' },
      },
    },
  },
  {
    name: 'quaternius_get_pack_details',
    description: 'Record owner-observed details for one official Quaternius pack page. Validates the page host as quaternius.com. Does not fetch or scrape the page; returns a manual-verification checklist.',
    inputSchema: {
      type: 'object',
      required: ['page_url'],
      properties: {
        page_url: { type: 'string', description: 'Official https://quaternius.com/... pack page URL' },
        title: { type: 'string' },
        licence: { type: 'string', description: 'Exact licence text shown on the pack details panel, e.g. "CC0" or "Quaternius Asset License 1.0"' },
        tier: { type: 'string', description: 'Exact tier downloaded, e.g. "Standard (free subset)" or "Source kit". Owner-observed.' },
        formats: { type: 'string', description: 'Formats offered/seen, e.g. "FBX, OBJ, Blend, glTF"' },
        notes: { type: 'string' },
      },
    },
  },
  {
    name: 'quaternius_get_download_handoff',
    description: 'Explain how to obtain a pack through the official Quaternius site Download control. Never fabricates a direct file or CDN URL.',
    inputSchema: {
      type: 'object',
      required: ['page_url'],
      properties: { page_url: { type: 'string', description: 'Official quaternius.com pack page URL' } },
    },
  },
  {
    name: 'quaternius_record_pack',
    description: 'Record an owner-confirmed Quaternius acquisition. Requires explicit confirmation of the exact per-pack licence AND that the selected tier is free. Records licence evidence, local size and a LOCALLY calculated SHA-256 (never provider-verified).',
    inputSchema: {
      type: 'object',
      required: ['page_url', 'pack_name', 'licence', 'owner_confirmed_licence', 'owner_confirmed_free_tier', 'tier_confirmation'],
      properties: {
        page_url: { type: 'string', description: 'Official quaternius.com pack page URL' },
        pack_name: { type: 'string' },
        licence: { type: 'string', description: 'Exact licence string for THIS pack, as shown on the page and/or inside the pack licence .txt' },
        owner_confirmed_licence: { type: 'boolean', description: 'Must be exactly true: the owner has read and accepts this exact licence' },
        owner_confirmed_free_tier: { type: 'boolean', description: 'Must be exactly true: the owner confirmed the selected tier is free, not paid/Patreon-only' },
        tier_confirmation: { type: 'string', description: 'What the owner saw about price/tier, recorded verbatim' },
        licence_file_name: { type: 'string', description: 'Licence file included in the pack, e.g. "License.txt"' },
        licence_file_path: { type: 'string', description: 'Project-relative path to the included licence file, used to compute its SHA-256' },
        licence_file_note: { type: 'string', description: 'Note if the included licence file is unavailable' },
        local_path: { type: 'string', description: 'Project-relative folder or archive under assets/external/quaternius/' },
        formats: { type: 'string' },
        intended_use: { type: 'string' },
        stage: { type: 'string', description: 'One of: ' + STAGES.join(', ') },
        godot_import_evidence: { type: 'string' },
        scene_reference: { type: 'string' },
        project_root: { type: 'string' },
      },
    },
  },
  {
    name: 'quaternius_record_manual_import',
    description: 'Record a pack the owner has already downloaded and safely placed inside assets/external/quaternius/. Validates project-relative containment (realpath + symlink), requires confirm_import=true, and computes local file count, byte size and SHA-256 of the licence/readme if present.',
    inputSchema: {
      type: 'object',
      required: ['page_url', 'pack_name', 'destination', 'confirm_import'],
      properties: {
        page_url: { type: 'string', description: 'Official quaternius.com pack page URL' },
        pack_name: { type: 'string' },
        destination: { type: 'string', description: 'Project-relative folder inside assets/external/quaternius/, e.g. "cubeworldkit"' },
        confirm_import: { type: 'boolean', description: 'Must be exactly true' },
        licence: { type: 'string', description: 'Exact licence for this pack (defaults to "UNRECORDED - verify licence")' },
        intended_use: { type: 'string' },
        project_root: { type: 'string' },
      },
    },
  },
];

/* -------------------------------------------------------------- tool impls */
function tListPacks(args) {
  const cat = String(args.category || '').trim().toLowerCase();
  const packs = KNOWN_PACKS.filter((p) => !cat || p.category === cat);
  return {
    provider: 'quaternius',
    status: 'catalogue_discovery_only',
    catalogue_url: CATALOGUE_URL,
    faq_url: FAQ_URL,
    licence_url: LICENCE_URL,
    no_api_note: 'Quaternius has no documented public API for this integration. This connector makes no network requests, does not scrape and does not enumerate download URLs. Browser navigation is required.',
    licence_reminder: LICENCE_REMINDER,
    recommended_packs: packs.map((p) => ({
      slug: p.slug,
      title: p.title,
      page_url: p.page_url,
      category: p.category,
      contents: p.contents,
      formats: p.formats,
      use_for: p.use_for,
      page_licence_as_seen: p.page_licence_as_seen,
      licence_status: 'MUST BE CHECKED BY THE OWNER on the official page and in the included licence file',
      tier_note: p.tier_note,
    })),
    next_steps: [
      '1. Open the pack page in a browser and read its licence panel and price/tier.',
      '2. Use the site Download control; do not expect this connector to fetch files.',
      '3. Inspect the licence .txt inside the downloaded pack.',
      '4. Record with quaternius_record_pack, including licence confirmations.',
      '5. Place files under assets/external/quaternius/<pack_slug>/ and record with quaternius_record_manual_import.',
    ],
    warning: 'Do not download all five packs automatically. Pick only the packs this project needs.',
  };
}

function tGetPackDetails(args) {
  const url = String(args.page_url || '').trim();
  if (!url) throw fail('page_url is required');
  const href = assertQuaterniusUrl(url, 'page_url');
  const known = packByUrl(href);
  return {
    provider: 'quaternius',
    status: 'manual_verification_required',
    source_page: href,
    fetched: false,
    reason: 'No documented public API exists and this connector deliberately does not scrape. Fields are owner-observed only.',
    known_pack: known ? { slug: known.slug, title: known.title, contents: known.contents, tier_note: known.tier_note } : null,
    owner_supplied: {
      title: args.title || null,
      licence: args.licence || null,
      tier: args.tier || null,
      formats: args.formats || null,
      notes: args.notes || null,
    },
    checklist_before_recording: [
      'Licence read on the pack details panel',
      'Licence .txt inside the downloaded archive located and read',
      'Price/tier confirmed as free for this specific pack',
      'Exact tier recorded if the pack offers a free subset and a paid Source kit',
      'Formats noted (FBX / OBJ / Blend / glTF)',
    ],
    licence_reminder: LICENCE_REMINDER,
  };
}

function tGetDownloadHandoff(args) {
  const url = String(args.page_url || '').trim();
  if (!url) throw fail('page_url is required');
  const href = assertQuaterniusUrl(url, 'page_url');
  const known = packByUrl(href);
  return {
    provider: 'quaternius',
    mode: 'manual_official_handoff',
    source_page: href,
    pack: known ? { slug: known.slug, title: known.title } : null,
    direct_file_url: null,
    why_no_direct_url: 'No documented public API or stable official direct-download endpoint has been established. Fabricating a CDN/file URL would risk fetching the wrong or paid-tier artifact, so this connector returns none.',
    instructions: [
      '1. Open ' + href + ' in a browser.',
      '2. Read the licence panel and confirm the price/tier shown for this pack.',
      '3. Use the page\'s own Download control (do not construct a URL by hand).',
      '4. Save the archive, then inspect the licence .txt inside it.',
      '5. Extract into assets/external/quaternius/' + (known ? known.slug : '<pack_slug>') + '/',
      '6. Call quaternius_record_manual_import with confirm_import=true.',
    ],
    if_tier_is_paid: 'Stop. Do not download or record paid-only / Patreon-only content as free.',
    faq_url: FAQ_URL,
    licence_url: LICENCE_URL,
  };
}

async function tRecordPack(args) {
  const url = String(args.page_url || '').trim();
  const name = String(args.pack_name || '').trim();
  if (!url || !name) throw fail('page_url and pack_name are required');

  const href = assertQuaterniusUrl(url, 'page_url');

  // Hard legality gate: no acquisition record without explicit owner confirmation.
  if (args.owner_confirmed_licence !== true) {
    throw fail('refused: owner_confirmed_licence must be exactly true. The owner must read and accept the exact per-pack licence first.');
  }
  if (args.owner_confirmed_free_tier !== true) {
    throw fail('refused: owner_confirmed_free_tier must be exactly true. The owner must confirm on the official page that this tier is free, not paid or Patreon-only.');
  }
  const licence = String(args.licence || '').trim();
  if (!licence) throw fail('refused: licence is required. Pass the exact licence string shown on the pack page / included licence file.');
  const tierConf = String(args.tier_confirmation || '').trim();
  if (!tierConf) throw fail('refused: tier_confirmation is required. Record what the owner actually saw about price/tier.');

  const stage = checkStage(args.stage, args);
  const root = projectRoot(args.project_root);

  let localAbs = null;
  let bytes = null;
  let localSha = null;
  let computedStage = stage || 'manually_downloaded';

  if (args.local_path) {
    localAbs = await resolveDestination(root, args.local_path, { mustExist: true });
    const st = await fsp.stat(localAbs);
    bytes = st.isDirectory() ? null : st.size;
    if (!st.isDirectory()) localSha = await sha256OfFile(localAbs);
    if (!computedStage || computedStage === 'manually_downloaded') computedStage = 'checksum_recorded';
  }

  let licenceFileSha = null;
  let licenceFileRel = null;
  if (args.licence_file_path) {
    const lfAbs = await resolveDestination(root, args.licence_file_path, { mustExist: true });
    licenceFileSha = await sha256OfFile(lfAbs);
    licenceFileRel = path.relative(root, lfAbs);
  }

  const entry = {
    schema_version: MANIFEST_SCHEMA_VERSION,
    provider: PROVIDER,
    event: 'pack_recorded',
    recorded_utc: new Date().toISOString(),
    asset_id: slugify(args.pack_name),
    pack_name: name,
    source_page: href,
    catalogued: Boolean(packByUrl(href)),
    license: licence,
    license_is_qal: /quaternius asset licen|qal/i.test(licence),
    license_evidence: {
      page_observed: true,
      included_file_name: args.licence_file_name || null,
      included_file_path: licenceFileRel,
      included_file_sha256_locally_calculated: licenceFileSha,
      note: args.licence_file_note || (licenceFileSha ? null : 'Included licence file not supplied to this record'),
    },
    tier_confirmation: tierConf,
    owner_confirmed_licence: true,
    owner_confirmed_free_tier: true,
    formats: args.formats ? String(args.formats) : null,
    local_path: args.local_path ? path.relative(root, localAbs) : null,
    bytes,
    sha256_locally_calculated: localSha,
    hash_verified: false,
    checksum_note: 'Locally calculated SHA-256 for provenance. Quaternius publishes no per-file hash; this is NOT provider-verified.',
    stage: computedStage,
    import_status: computedStage,
    godot_import_evidence: args.godot_import_evidence || null,
    scene_reference: args.scene_reference || null,
    intended_use: args.intended_use || 'unspecified',
    attribution: 'Not required for CC0. QAL also does not require attribution.',
    standalone_redistribution_prohibited: true,
    redistribution_note: 'QAL forbids reselling or redistributing the assets themselves as standalone assets or packs. Project policy forbids redistributing source assets in any case. Shipping them incorporated in the finished game is permitted.',
  };

  const manifestPath = await appendManifest(root, entry);
  return {
    provider: 'quaternius',
    ok: true,
    recorded: name,
    stage: computedStage,
    manifest: manifestPath,
    hash_verified: false,
    notice: 'Recorded as owner-confirmed. Keep the pack licence/readme files with the assets and never mark this provider-verified.',
  };
}

async function tRecordManualImport(args) {
  const url = String(args.page_url || '').trim();
  const name = String(args.pack_name || '').trim();
  if (!url || !name) throw fail('page_url and pack_name are required');
  if (args.confirm_import !== true) {
    throw fail('refused: confirm_import must be exactly true. Confirm the files are already downloaded and placed deliberately.');
  }
  const href = assertQuaterniusUrl(url, 'page_url');
  const dest = String(args.destination || '').trim();
  if (!dest) throw fail('destination is required');

  const root = projectRoot(args.project_root);
  const abs = await resolveDestination(root, dest, { mustExist: true });
  const lst = await fsp.lstat(abs);
  if (lst.isSymbolicLink()) throw fail('destination is a symlink (rejected)');
  const st = await fsp.stat(abs);
  if (!st.isDirectory()) throw fail('destination must be a folder, not a file: ' + dest);

  // Inventory the folder without following symlinks outside the provider base.
  const { baseReal } = await providerBase(root);
  let files = 0;
  let totalBytes = 0;
  let licenceFile = null;
  const licenceHashes = [];
  const stack = [abs];
  while (stack.length) {
    const dir = stack.pop();
    for (const ent of await fsp.readdir(dir, { withFileTypes: true })) {
      const full = path.join(dir, ent.name);
      let real;
      try { real = fs.realpathSync(full); } catch { continue; }
      if (!insideDir(baseReal, real)) throw fail('folder entry resolves outside the provider folder (symlink rejected): ' + ent.name);
      if (ent.isSymbolicLink()) throw fail('symlink inside import destination rejected: ' + ent.name);
      if (ent.isDirectory()) { stack.push(full); continue; }
      if (!ent.isFile()) continue;
      files += 1;
      const fst = await fsp.stat(full);
      totalBytes += fst.size;
      if (/licen[cs]e|readme/i.test(ent.name)) {
        licenceFile = licenceFile || path.relative(root, full);
        licenceHashes.push({ file: path.relative(root, full), sha256_locally_calculated: await sha256OfFile(full) });
      }
    }
  }
  if (files === 0) throw fail('destination folder is empty; nothing to record');

  const licence = String(args.licence || '').trim() || 'UNRECORDED - verify licence';
  const entry = {
    schema_version: MANIFEST_SCHEMA_VERSION,
    provider: PROVIDER,
    event: 'manual_import',
    recorded_utc: new Date().toISOString(),
    asset_id: slugify(name),
    pack_name: name,
    source_page: href,
    license: licence,
    license_is_qal: /quaternius asset licen|qal/i.test(licence),
    local_path: path.relative(root, abs),
    file_count: files,
    bytes: totalBytes,
    license_files: licenceHashes,
    license_file_primary: licenceFile,
    hash_verified: false,
    checksum_note: 'Folder size and licence-file SHA-256 are locally calculated. Not provider-verified.',
    stage: 'checksum_recorded',
    import_status: 'downloaded_manually',
    godot_imported: false,
    integrated_in_game: false,
    note: 'Folder presence does NOT mean Godot imported it or that a scene uses it.',
    intended_use: args.intended_use || 'unspecified',
    standalone_redistribution_prohibited: true,
  };

  const manifestPath = await appendManifest(root, entry);
  return {
    provider: 'quaternius',
    ok: true,
    recorded: name,
    local_path: path.relative(root, abs),
    file_count: files,
    bytes: totalBytes,
    license_file_primary: licenceFile,
    stage: 'checksum_recorded',
    manifest: manifestPath,
    reminder: 'Next legal step is a Godot import; that is a separate action and must be recorded with evidence before any integration claim.',
  };
}

/* ------------------------------------------------------------ MCP dispatch */
const handlers = {
  quaternius_list_recommended_packs: tListPacks,
  quaternius_get_pack_details: tGetPackDetails,
  quaternius_get_download_handoff: tGetDownloadHandoff,
  quaternius_record_pack: tRecordPack,
  quaternius_record_manual_import: tRecordManualImport,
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
          instructions: 'Quaternius official-catalogue handoff and licence/provenance recording. No public API; this server makes no network requests and downloads nothing.',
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
        if (!fn) return sendErr(-32602, 'unknown tool: ' + name);
        const out = await fn(args);
        send({ content: [{ type: 'text', text: JSON.stringify(out, null, 2) }], isError: false });
        return;
      }
      default:
        return sendErr(-32601, 'method not found: ' + method);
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
  process.stderr.write('[quaternius] ' + SERVER_NAME + ' v' + SERVER_VERSION + ' ready on stdio\n');
}

module.exports = {
  _internals: {
    findRootFrom, projectRoot, insideDir, resolveDestination, providerBase,
    verifyParentStillContained, assertQuaterniusUrl, slugify,
    readManifest, appendManifest, emptyManifest, manifestFile,
    checkStage, sha256OfFile, STAGES, KNOWN_PACKS, MANIFEST_SCHEMA_VERSION,
  },
};

if (require.main === module) main();
