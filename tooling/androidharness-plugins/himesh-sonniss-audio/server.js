#!/usr/bin/env node
/*
 * himesh-sonniss-audio — MCP server (stdio, JSON-RPC 2.0, newline-delimited).
 *
 * Self-contained: Node built-ins only. No npm dependencies. No network code at all.
 *
 * WHAT THIS IS
 *   A bundle index, local provenance manager and licence guide for the official
 *   Sonniss #GameAudioGDC 2026 bundle. It is NOT a large-file downloader.
 *
 * WHY THERE IS NO DOWNLOADER
 *   The bundle is 7.47GB+ across five separately named ZIP parts. The project's
 *   connector security policy caps a single file at 100 MiB and a process at
 *   250 MiB. Those caps are correct and are NOT raised here. The owner downloads
 *   parts in a browser from the official page; this server records what landed.
 *
 * LICENCE POSITION (EULA v2.0, effective 27 August 2026, verified):
 *   - worldwide, non-exclusive, royalty-free; personal and commercial use
 *   - modification allowed; no attribution required
 *   - synchronisation in games/film/TV/interactive projects allowed
 *   - may NOT sell the effects "as they come"
 *   - may NOT distribute/publish/sub-license the effects AS sound effects,
 *     modified or re-designed, on their own or inside a library/sample pack
 *   - finished projects may be shared, published and sold normally
 *   - team members working on the project may be given the files
 *   - NO AI TRAINING: expressly prohibited, including sound-generation models
 *
 *   This server therefore never sends audio bytes anywhere, never generates
 *   embeddings, and never performs AI recognition. Filenames and ordinary
 *   metadata only.
 */
'use strict';

const fs = require('fs');
const fsp = fs.promises;
const path = require('path');
const crypto = require('crypto');

const SERVER_NAME = 'himesh-sonniss-audio';
const SERVER_VERSION = '1.0.0';
const PROVIDER = 'sonniss';
const PRODUCT = 'gdc2026';
const ROOT_ENV = 'SONNISS_PROJECT_ROOT';
const PROJECT_MARKER = 'project.godot';
const MANIFEST_SCHEMA_VERSION = 1;

const LANDING_URL = 'https://gdc.sonniss.com/';
const EULA_URL = 'https://sonniss.com/gdc-bundle-license/';
const EULA_VERSION = '2.0';
const EULA_EFFECTIVE = '2026-08-27';

const BUNDLE_SIZE_CLAIM = '7.47GB+';
const FILE_COUNT_CLAIM = '347+ sound-effect files';

const ARCHIVE_SUBDIR = PRODUCT + '/archives';
const AUDIO_SUBDIR = PRODUCT + '/audio';

const PARTS = [
  { part: 1, filename: 'Sonniss.com-GDC2026-GameAudioBundle1of5.zip', url: 'https://downloads.sonniss.com/Sonniss.com-GDC2026-GameAudioBundle1of5.zip' },
  { part: 2, filename: 'Sonniss.com-GDC2026-GameAudioBundle2of5.zip', url: 'https://downloads.sonniss.com/Sonniss.com-GDC2026-GameAudioBundle2of5.zip' },
  { part: 3, filename: 'Sonniss.com-GDC2026-GameAudioBundle3of5.zip', url: 'https://downloads.sonniss.com/Sonniss.com-GDC2026-GameAudioBundle3of5.zip' },
  { part: 4, filename: 'Sonniss.com-GDC2026-GameAudioBundle4of5.zip', url: 'https://downloads.sonniss.com/Sonniss.com-GDC2026-GameAudioBundle4of5.zip' },
  { part: 5, filename: 'Sonniss.com-GDC2026-GameAudioBundle5of5.zip', url: 'https://downloads.sonniss.com/Sonniss.com-GDC2026-GameAudioBundle5of5.zip' },
];

const AUDIO_EXTS = new Set(['.wav', '.ogg', '.flac', '.mp3', '.aif', '.aiff', '.opus', '.m4a', '.wv']);
const STAGES = ['pending_download', 'manually_downloaded', 'checksum_recorded',
  'safely_extracted', 'godot_imported', 'integrated_in_game'];

function log(...a) { process.stderr.write('[sonniss] ' + a.join(' ') + '\n'); }
function fail(msg) { const e = new Error(msg); e.tool = true; return e; }

function toInt(v, dflt, min, max) {
  const n = Number(v);
  if (!Number.isFinite(n)) return dflt;
  return Math.min(max, Math.max(min, Math.trunc(n)));
}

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

async function resolveSonnissPath(root, relative, subdir, { mustExist = false } = {}) {
  if (typeof relative !== 'string' || !relative.trim()) throw fail('path is required');
  if (path.isAbsolute(relative)) throw fail('path must be relative, not absolute');
  if (relative.includes('\0')) throw fail('invalid path');

  const { baseReal } = await providerBase(root);
  const allowed = path.join(baseReal, subdir);
  await fsp.mkdir(allowed, { recursive: true });
  const allowedReal = fs.realpathSync(allowed);
  if (!insideDir(baseReal, allowedReal)) throw fail('allowed subfolder escapes the provider folder (rejected)');

  const abs = path.resolve(allowedReal, relative);
  if (!insideDir(allowedReal, abs)) {
    throw fail('path escapes the allowed Sonniss folder ' + subdir + ' (path traversal rejected)');
  }

  let probe = path.dirname(abs);
  while (!fs.existsSync(probe) && probe !== path.dirname(probe)) probe = path.dirname(probe);
  const probeReal = fs.realpathSync(probe);
  if (!insideDir(allowedReal, probeReal)) {
    throw fail('path resolves outside the allowed folder via a symlink (rejected)');
  }
  if (mustExist && !fs.existsSync(abs)) throw fail('path does not exist: ' + relative);
  return abs;
}

/* ---------------------------------------------------------------- helpers */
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

async function sniffZip(abs) {
  const fh = await fsp.open(abs, 'r');
  try {
    const buf = Buffer.alloc(4);
    await fh.read(buf, 0, 4, 0);
    return buf;
  } finally {
    await fh.close();
  }
}

function partByNumber(n) {
  return PARTS.find((p) => p.part === n) || null;
}

function checkStage(stage, args) {
  if (!stage) return null;
  if (!STAGES.includes(stage)) throw fail('unknown stage "' + stage + '". Allowed: ' + STAGES.join(', '));
  if (stage === 'godot_imported' && !args.godot_import_evidence) {
    throw fail('stage "godot_imported" requires godot_import_evidence');
  }
  if (stage === 'integrated_in_game' && !args.scene_reference) {
    throw fail('stage "integrated_in_game" requires scene_reference');
  }
  return stage;
}

/* ---------------------------------------------------------------- manifest */
let manifestChain = Promise.resolve();
function withManifestLock(fn) {
  const run = manifestChain.then(fn, fn);
  manifestChain = run.then(() => {}, () => {});
  return run;
}

function manifestFile(root) {
  return path.join(root, 'assets', 'external', PROVIDER, PRODUCT, 'manifest.json');
}

function emptyManifest() {
  return {
    schema_version: MANIFEST_SCHEMA_VERSION,
    provider: PROVIDER,
    product: PRODUCT,
    bundle: '#GameAudioGDC 2026',
    eula_version: EULA_VERSION,
    eula_effective: EULA_EFFECTIVE,
    eula_url: EULA_URL,
    ai_training_prohibited: true,
    standalone_redistribution_prohibited: true,
    note: 'Acquisition events are append-only. A file existing locally is NOT proof of extraction, import or integration.',
    entries: [],
  };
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
    throw fail('existing manifest.json has an unexpected shape; refusing to overwrite it');
  }
  if (parsed.schema_version !== MANIFEST_SCHEMA_VERSION) {
    throw fail('manifest.json schema_version ' + parsed.schema_version + ' is not supported (expected ' + MANIFEST_SCHEMA_VERSION + '); refusing to modify it');
  }
  if (!Array.isArray(parsed.entries)) throw fail('manifest.json entries is not an array; refusing to overwrite it');
  return parsed;
}

async function appendManifest(root, entry) {
  return withManifestLock(async () => {
    await fsp.mkdir(path.join(root, 'assets', 'external', PROVIDER, PRODUCT), { recursive: true });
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

/* ------------------------------------------------------------------ tools */
const NO_AI_NOTE =
  'Sonniss EULA v2.0 expressly prohibits using these sound effects to train, develop or enhance AI ' +
  'technologies, including sound-generation models. This connector never uploads audio, never builds ' +
  'embeddings and never runs recognition. Filenames and ordinary metadata only.';

const NO_DOWNLOAD_NOTE =
  'This connector does not download. The bundle is 7.47GB+ across five parts; the project policy caps a ' +
  'file at 100 MiB and a process at 250 MiB, and those caps are not bypassed. Download in a browser from ' +
  'the official page, then record what landed.';

const tools = [
  {
    name: 'sonniss_list_gdc2026_parts',
    description: 'Return the five exact official primary ZIP part URLs and the official bundle landing page. Notes that the official Google Drive mirror and torrent are linked from that page. Downloads nothing.',
    inputSchema: {
      type: 'object',
      properties: {
        include_storage_guidance: { type: 'boolean', description: 'Include the free-space warning and part-selection guidance (default true)' },
      },
    },
  },
  {
    name: 'sonniss_get_license_summary',
    description: 'Return the current #GameAudioGDC EULA version, effective date, official URL and a plain-language summary of every grant and restriction, including the AI-training prohibition.',
    inputSchema: { type: 'object', properties: {} },
  },
  {
    name: 'sonniss_get_tracklist_reference',
    description: 'Point to the official bundle page from which the official track list is linked. Does not fabricate a Google Sheets URL and does not fetch the sheet.',
    inputSchema: { type: 'object', properties: {} },
  },
  {
    name: 'sonniss_record_downloaded_part',
    description: 'After the owner manually downloads one official part, record it: part number, exact official source URL, project-relative archive path, byte size and a LOCALLY calculated SHA-256. Verifies the file really exists and is a ZIP. Never downloads.',
    inputSchema: {
      type: 'object',
      required: ['part_number', 'local_archive_path', 'confirm_recorded'],
      properties: {
        part_number: { type: 'integer', description: '1..5' },
        local_archive_path: { type: 'string', description: 'Project-relative path under assets/external/sonniss/gdc2026/archives/' },
        confirm_recorded: { type: 'boolean', description: 'Must be exactly true: the owner confirms this official part was downloaded manually' },
        expected_bytes: { type: 'integer', description: 'Optional: if supplied, must match the file on disk' },
        expected_sha256: { type: 'string', description: 'Optional: if supplied, must match the locally calculated digest' },
        source_url: { type: 'string', description: 'Optional override; must be one of the five official URLs' },
        project_root: { type: 'string' },
      },
    },
  },
  {
    name: 'sonniss_record_extracted_audio',
    description: 'Record one individual audio file safely extracted from a recorded part. Computes local bytes and SHA-256. Never infers supplier or category from an ambiguous filename. Carries AI-training and redistribution prohibition flags.',
    inputSchema: {
      type: 'object',
      required: ['part_number', 'filename', 'local_path', 'confirm_recorded'],
      properties: {
        part_number: { type: 'integer', description: 'Source part number 1..5' },
        filename: { type: 'string', description: 'Exact filename as it exists in the archive, e.g. "Door_Wood_Slam_01.wav"' },
        local_path: { type: 'string', description: 'Project-relative path under assets/external/sonniss/gdc2026/audio/' },
        confirm_recorded: { type: 'boolean', description: 'Must be exactly true' },
        supplier: { type: 'string', description: 'Vendor name ONLY if the official track list states it. Never infer from the filename.' },
        category: { type: 'string', description: 'Category ONLY if the official track list states it. Never infer.' },
        intended_use: { type: 'string' },
        stage: { type: 'string', description: 'One of: ' + STAGES.join(', ') },
        godot_import_evidence: { type: 'string' },
        scene_reference: { type: 'string' },
        project_root: { type: 'string' },
      },
    },
  },
  {
    name: 'sonniss_list_local_assets',
    description: 'List only what exists inside the Sonniss provider folder and its manifest: recorded parts, recorded audio entries and files under archives/ and audio/. Never browses arbitrary filesystem paths.',
    inputSchema: {
      type: 'object',
      properties: {
        include_files: { type: 'boolean', description: 'Also list files found under archives/ and audio/ (names and bytes only; default true)' },
        limit: { type: 'integer', description: 'Max files to list per folder (default 200, max 500)' },
        project_root: { type: 'string' },
      },
    },
  },
];

/* -------------------------------------------------------------- tool impls */
function tListParts(args) {
  const guidance = args.include_storage_guidance !== false;
  return {
    provider: 'sonniss',
    product: PRODUCT,
    landing_page: LANDING_URL,
    eula_url: EULA_URL,
    eula_version: EULA_VERSION,
    claimed_bundle_size: BUNDLE_SIZE_CLAIM,
    claimed_file_count: FILE_COUNT_CLAIM,
    parts: PARTS.map((p) => ({
      part: p.part,
      filename: p.filename,
      official_url: p.url,
      approx_share: 'about one fifth of a 7.47GB+ bundle',
    })),
    mirrors: {
      google_drive: 'linked from the official landing page - this connector does not know or invent the mirror URL',
      official_torrent: 'linked from the official landing page; the EULA permits seeding official Sonniss torrents',
      policy: 'Open ' + LANDING_URL + ' and use the link shown there. Never construct or guess a mirror URL.',
    },
    no_download_note: NO_DOWNLOAD_NOTE,
    storage_guidance: guidance ? [
      'The complete bundle is ' + BUNDLE_SIZE_CLAIM + '. Check free space before starting.',
      'Download individual parts only when you actually need them; the official page offers each part separately.',
      'Do not assume all five parts are needed to extract one part. Validate the archive structure after the first download.',
      'Prefer downloading one part, extracting it, and reviewing before fetching the next.',
      'Place archives under assets/external/sonniss/gdc2026/archives/ and extracted audio under .../audio/.',
    ] : null,
    licence_warning: NO_AI_NOTE,
  };
}

function tLicenseSummary() {
  return {
    provider: 'sonniss',
    bundle: '#GameAudioGDC 2026',
    eula_version: EULA_VERSION,
    effective_date: EULA_EFFECTIVE,
    eula_url: EULA_URL,
    governing_law: 'English law; exclusive jurisdiction of the English courts',
    grants: [
      'Worldwide, non-exclusive, royalty-free licence.',
      'Unlimited number of projects, for the lifetime of the licensee.',
      'Personal and commercial use.',
      'Modification allowed.',
      'No attribution required.',
      'Public performance / synchronisation within the licensee\'s project, including games, film, TV, video, podcasts, apps and interactive projects.',
      'Finished projects may be shared, published and sold in the normal way.',
      'Files may be shared with team members working on the licensee\'s projects.',
      'Seeding official Sonniss-published torrents is permitted.',
    ],
    restrictions: [
      'May not modify the effects with intent to claim authorship of the original recording.',
      'May not sell the sound effects "as they come" (selling them inside a finished project is allowed).',
      'May not distribute, publish, sub-license or otherwise supply the effects AS sound effects to anyone, whether unmodified, modified or re-designed, and whether alone or inside a library, sample pack, asset pack, template or SDK.',
      'Re-designed and manipulated sounds remain licensed material under the same agreement.',
      'May not use the effects to train, develop or enhance AI technologies, including sound-generation systems; no sublicensing of those rights without written permission.',
      'This applies only to Sonniss-published torrents; third-party repacks/re-uploads are not covered.',
    ],
    ai_training_prohibited: true,
    standalone_redistribution_prohibited: true,
    agent_policy: NO_AI_NOTE,
    project_policy: 'Never commit Sonniss archives or extracted WAVs to a public repository. Include them only as synchronised audio inside the finished game.',
  };
}

function tTracklistReference() {
  return {
    provider: 'sonniss',
    bundle: '#GameAudioGDC 2026',
    landing_page: LANDING_URL,
    tracklist_url: null,
    why_null: 'The official track list is a Google Sheets document linked from the bundle landing page. This connector does not fabricate or guess that URL, and does not fetch the sheet.',
    how_to_use: [
      '1. Open ' + LANDING_URL + ' in a browser.',
      '2. Follow the official track-list link shown on that page.',
      '3. Search the sheet for the effects you need (category / vendor / filename).',
      '4. Note the exact filenames you want.',
      '5. After downloading and extracting a part, confirm each chosen file actually exists locally before recording it.',
    ],
    rules: [
      'Never claim a track exists unless it is in the official sheet or physically present in a local archive.',
      'Never infer a supplier or category from an ambiguous filename.',
      'Reading the sheet is fine; do not upload audio anywhere.',
    ],
    no_download_note: NO_DOWNLOAD_NOTE,
  };
}

async function tRecordPart(args) {
  if (args.confirm_recorded !== true) {
    throw fail('refused: confirm_recorded must be exactly true. The owner must confirm the official part was downloaded manually in a browser.');
  }
  const n = Number(args.part_number);
  if (!Number.isInteger(n) || n < 1 || n > 5) throw fail('part_number must be an integer 1..5');
  const part = partByNumber(n);

  let sourceUrl = part.url;
  if (args.source_url) {
    const supplied = String(args.source_url).trim();
    if (!PARTS.some((p) => p.url === supplied)) {
      throw fail('source_url is not one of the five official Sonniss part URLs; refusing to record an unofficial source');
    }
    sourceUrl = supplied;
  }

  const root = projectRoot(args.project_root);
  const abs = await resolveSonnissPath(root, args.local_archive_path, ARCHIVE_SUBDIR, { mustExist: true });

  const real = fs.realpathSync(abs);
  const allowedReal = fs.realpathSync(path.join(root, 'assets', 'external', PROVIDER, ARCHIVE_SUBDIR));
  if (!insideDir(allowedReal, real)) throw fail('archive resolves outside the archives folder (symlink rejected)');

  const st = await fsp.stat(real);
  if (!st.isFile()) throw fail('local_archive_path must be a file');

  if (args.expected_bytes !== undefined && Number(args.expected_bytes) !== st.size) {
    throw fail('expected_bytes ' + args.expected_bytes + ' does not match the file on disk (' + st.size + ')');
  }

  const magic = await sniffZip(real);
  const isZip = magic[0] === 0x50 && magic[1] === 0x4b; // 'PK'
  if (!isZip) {
    throw fail('file does not look like a ZIP (missing PK signature). An HTML error page saved as .zip is a common cause; refusing to record it.');
  }

  const sha = await sha256OfFile(real);
  if (args.expected_sha256 && String(args.expected_sha256).toLowerCase() !== sha) {
    throw fail('expected_sha256 does not match the locally calculated digest');
  }

  const entry = {
    schema_version: MANIFEST_SCHEMA_VERSION,
    provider: PROVIDER,
    product: PRODUCT,
    event: 'archive_downloaded_manually',
    recorded_utc: new Date().toISOString(),
    part: n,
    filename: part.filename,
    official_source_url: sourceUrl,
    local_path: path.relative(root, real),
    bytes: st.size,
    sha256_locally_calculated: sha,
    hash_verified: false,
    checksum_note: 'Locally calculated SHA-256. Sonniss publishes no per-part hash in this integration; this is NOT provider-verified.',
    verified_zip_signature: true,
    acquisition_mode: 'manual_browser_download',
    downloaded_by_connector: false,
    eula_version: EULA_VERSION,
    ai_training_prohibited: true,
    standalone_redistribution_prohibited: true,
    stage: 'checksum_recorded',
    import_status: 'archive_present',
    note: 'An archive existing locally does NOT mean it was extracted, imported into Godot, or used in a scene.',
  };

  const manifestPath = await appendManifest(root, entry);
  return {
    provider: 'sonniss',
    ok: true,
    recorded_part: n,
    filename: part.filename,
    bytes: st.size,
    sha256_locally_calculated: sha,
    hash_verified: false,
    manifest: manifestPath,
    next: 'Extract safely in a staging folder, inspect entries, then record chosen files with sonniss_record_extracted_audio.',
  };
}

async function tRecordAudio(args) {
  if (args.confirm_recorded !== true) {
    throw fail('refused: confirm_recorded must be exactly true.');
  }
  const n = Number(args.part_number);
  if (!Number.isInteger(n) || n < 1 || n > 5) throw fail('part_number must be an integer 1..5');
  const filename = String(args.filename || '').trim();
  if (!filename) throw fail('filename is required');

  const ext = path.extname(filename).toLowerCase();
  if (!AUDIO_EXTS.has(ext)) {
    throw fail('filename extension "' + ext + '" is not a recognised audio type. Allowed: ' + Array.from(AUDIO_EXTS).join(', '));
  }

  const stage = checkStage(args.stage, args);
  const root = projectRoot(args.project_root);
  const abs = await resolveSonnissPath(root, args.local_path, AUDIO_SUBDIR, { mustExist: true });

  const real = fs.realpathSync(abs);
  const allowedReal = fs.realpathSync(path.join(root, 'assets', 'external', PROVIDER, AUDIO_SUBDIR));
  if (!insideDir(allowedReal, real)) throw fail('audio resolves outside the audio folder (symlink rejected)');

  const st = await fsp.stat(real);
  if (!st.isFile()) throw fail('local_path must be a file');

  const localName = path.basename(real);
  if (localName !== filename) {
    throw fail('filename does not match the file on disk ("' + localName + '"). Record the exact filename.');
  }

  const sha = await sha256OfFile(real);

  if (args.supplier && /unknown|n\/a|guess/i.test(String(args.supplier))) {
    throw fail('supplier must be omitted rather than guessed; pass only a value stated by the official track list');
  }
  if (args.category && /unknown|n\/a|guess/i.test(String(args.category))) {
    throw fail('category must be omitted rather than guessed; pass only a value stated by the official track list');
  }

  const entry = {
    schema_version: MANIFEST_SCHEMA_VERSION,
    provider: PROVIDER,
    product: PRODUCT,
    event: 'audio_extracted',
    recorded_utc: new Date().toISOString(),
    part: n,
    filename,
    local_path: path.relative(root, real),
    bytes: st.size,
    sha256_locally_calculated: sha,
    hash_verified: false,
    checksum_note: 'Locally calculated SHA-256. NOT provider-verified.',
    supplier: args.supplier || null,
    category: args.category || null,
    metadata_source: (args.supplier || args.category) ? 'owner supplied from official track list' : 'not supplied',
    metadata_inferred: false,
    intended_use: args.intended_use || 'unspecified',
    eula_version: EULA_VERSION,
    ai_training_prohibited: true,
    standalone_redistribution_prohibited: true,
    stage: stage || 'safely_extracted',
    import_status: 'extracted',
    godot_import_evidence: args.godot_import_evidence || null,
    scene_reference: args.scene_reference || null,
  };

  const manifestPath = await appendManifest(root, entry);
  return {
    provider: 'sonniss',
    ok: true,
    recorded: filename,
    bytes: st.size,
    sha256_locally_calculated: sha,
    stage: stage || 'safely_extracted',
    manifest: manifestPath,
    policy: {
      ai_training_prohibited: true,
      standalone_redistribution_prohibited: true,
      reminder: NO_AI_NOTE,
    },
  };
}

async function tListLocal(args) {
  const limit = toInt(args.limit, 200, 1, 500);
  const includeFiles = args.include_files !== false;
  const root = projectRoot(args.project_root);
  const { baseReal } = await providerBase(root);

  const doc = await readManifest(root);

  const listFolder = async (subdir) => {
    const dir = path.join(baseReal, subdir);
    const out = [];
    let entries;
    try { entries = await fsp.readdir(dir, { withFileTypes: true }); }
    catch { return { subdir, exists: false, files: [], truncated: false }; }
    let truncated = false;
    for (const ent of entries.sort((a, b) => a.name.localeCompare(b.name))) {
      if (!ent.isFile()) continue;
      if (out.length >= limit) { truncated = true; break; }
      const full = path.join(dir, ent.name);
      let real;
      try { real = fs.realpathSync(full); } catch { continue; }
      if (!insideDir(baseReal, real)) continue;
      const st = await fsp.stat(real);
      out.push({ name: ent.name, bytes: st.size });
    }
    return { subdir, exists: true, files: out, truncated };
  };

  const archives = includeFiles ? await listFolder(ARCHIVE_SUBDIR) : null;
  const audio = includeFiles ? await listFolder(AUDIO_SUBDIR) : null;

  return {
    provider: 'sonniss',
    product: PRODUCT,
    manifest_path: path.relative(root, manifestFile(root)),
    manifest_exists: fs.existsSync(manifestFile(root)),
    entry_count: doc.entries.length,
    recorded_parts: doc.entries.filter((e) => e.event === 'archive_downloaded_manually').map((e) => ({ part: e.part, filename: e.filename, bytes: e.bytes, stage: e.stage })),
    recorded_audio: doc.entries.filter((e) => e.event === 'audio_extracted').map((e) => ({ part: e.part, filename: e.filename, bytes: e.bytes, stage: e.stage })),
    archives_folder: archives,
    audio_folder: audio,
    scope_note: 'Lists only assets/external/sonniss/. No arbitrary filesystem browsing.',
    policy: { ai_training_prohibited: true, standalone_redistribution_prohibited: true },
  };
}

/* ------------------------------------------------------------ MCP dispatch */
const handlers = {
  sonniss_list_gdc2026_parts: tListParts,
  sonniss_get_license_summary: tLicenseSummary,
  sonniss_get_tracklist_reference: tTracklistReference,
  sonniss_record_downloaded_part: tRecordPart,
  sonniss_record_extracted_audio: tRecordAudio,
  sonniss_list_local_assets: tListLocal,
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
          instructions: 'Sonniss #GameAudioGDC 2026 bundle index and provenance recorder. No downloader: archives are downloaded by the owner in a browser. Never use these files for AI training.',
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
  process.stderr.write('[sonniss] ' + SERVER_NAME + ' v' + SERVER_VERSION + ' ready on stdio\n');
}

module.exports = {
  _internals: {
    findRootFrom, projectRoot, insideDir, providerBase, resolveSonnissPath,
    readManifest, appendManifest, emptyManifest, manifestFile,
    sha256OfFile, sniffZip, checkStage, toInt, STAGES, PARTS,
    MANIFEST_SCHEMA_VERSION, EULA_VERSION, EULA_EFFECTIVE, AUDIO_EXTS,
  },
};

if (require.main === module) main();
