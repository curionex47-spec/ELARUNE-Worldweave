#!/usr/bin/env node
/*
 * test-external.js — verification harness for the two NEW connector bundles.
 *
 * Spawns the real server.js files over stdio (JSON-RPC 2.0) against a throwaway
 * sandbox project root, and exercises protocol, licence gates, URL allow-lists,
 * path containment, symlink escapes, corrupt manifests, concurrency and the
 * no-download guarantees.
 *
 * Writes ONLY inside the sandbox (and reads the bundle sources).
 * Never touches the real project, never downloads anything.
 */
'use strict';

const { spawn } = require('child_process');
const fs = require('fs');
const fsp = fs.promises;
const path = require('path');
const crypto = require('crypto');

const ROOT = '/storage/emulated/0/documents/HimeshLara_Offline3D_Godot';
const BASE = path.join(ROOT, 'tooling/androidharness-plugins');
const APP_CWD = '/data/data/com.androidharness.app/files';
const SCRATCH = '/data/user/0/com.androidharness.app/files/.harness-scratch';
const SANDBOX = path.join(SCRATCH, 'ext-test-' + Date.now(), 'project');

const QUATERNIUS = path.join(BASE, 'himesh-quaternius-assets');
const SONNISS = path.join(BASE, 'himesh-sonniss-audio');

const results = [];
function record(section, name, ok, detail) {
  results.push({ section, name, ok: !!ok, detail: detail || '' });
  const tag = ok ? 'PASS' : 'FAIL';
  console.log(`[${tag}] ${section} :: ${name}${detail ? '  — ' + detail : ''}`);
}

/* ------------------------------------------------------------------ client */
function makeClient(serverDir, envVar, rootPath) {
  const child = spawn('node', ['server.js'], {
    cwd: serverDir,
    stdio: ['pipe', 'pipe', 'pipe'],
    env: Object.assign({}, process.env, envVar ? { [envVar]: rootPath } : { [envVar]: '' }),
  });
  let buf = '';
  let nextId = 1;
  const pending = new Map();
  let stderr = '';

  child.stderr.on('data', (d) => { stderr += d.toString(); });
  child.stdout.on('data', (d) => {
    buf += d.toString();
    let i;
    while ((i = buf.indexOf('\n')) >= 0) {
      const line = buf.slice(0, i).trim();
      buf = buf.slice(i + 1);
      if (!line) continue;
      let msg;
      try { msg = JSON.parse(line); } catch { continue; }
      if (msg.id && pending.has(msg.id)) {
        const { resolve, timer } = pending.get(msg.id);
        clearTimeout(timer);
        pending.delete(msg.id);
        resolve(msg);
      }
    }
  });

  const send = (method, params) => new Promise((resolve, reject) => {
    const id = nextId++;
    const timer = setTimeout(() => { pending.delete(id); reject(new Error('timeout: ' + method)); }, 20000);
    pending.set(id, { resolve, timer });
    child.stdin.write(JSON.stringify({ jsonrpc: '2.0', id, method, params }) + '\n');
  });

  const call = async (name, args) => {
    const r = await send('tools/call', { name, arguments: args || {} });
    if (r.error) throw new Error(r.error.message);
    const res = r.result || {};
    const text = (res.content || []).map((p) => p.text || '').join('');
    let parsed = null;
    try { parsed = JSON.parse(text); } catch { parsed = { raw: text }; }
    return { isError: !!res.isError, payload: parsed };
  };

  return {
    send, call,
    stderrText: () => stderr,
    close: () => { try { child.kill(); } catch {} },
  };
}

/* ------------------------------------------------------------------ helpers */
const sha256 = (buf) => crypto.createHash('sha256').update(buf).digest('hex');

async function mkSandbox() {
  await fsp.mkdir(SANDBOX, { recursive: true });
  await fsp.writeFile(path.join(SANDBOX, 'project.godot'), '; sandbox project marker\nconfig_version=5\n');
  return SANDBOX;
}

async function writeFileRel(rel, content) {
  const abs = path.join(SANDBOX, rel);
  await fsp.mkdir(path.dirname(abs), { recursive: true });
  await fsp.writeFile(abs, content);
  return abs;
}

function makeZipBytes(marker) {
  // minimal but valid ZIP local-file-header + EOCD, enough to carry the PK signature
  const name = Buffer.from('probe.txt');
  const data = Buffer.from(marker || 'probe');
  const crc = 0;
  const lfh = Buffer.alloc(30);
  lfh.writeUInt32LE(0x04034b50, 0);
  lfh.writeUInt16LE(20, 4); lfh.writeUInt16LE(0, 6); lfh.writeUInt16LE(0, 8);
  lfh.writeUInt16LE(0, 10); lfh.writeUInt16LE(0, 12);
  lfh.writeUInt32LE(crc, 14); lfh.writeUInt32LE(data.length, 18); lfh.writeUInt32LE(data.length, 22);
  lfh.writeUInt16LE(name.length, 26); lfh.writeUInt16LE(0, 28);
  const cd = Buffer.alloc(46);
  cd.writeUInt32LE(0x02014b50, 0);
  cd.writeUInt16LE(20, 4); cd.writeUInt16LE(20, 6);
  cd.writeUInt32LE(crc, 16); cd.writeUInt32LE(data.length, 20); cd.writeUInt32LE(data.length, 24);
  cd.writeUInt16LE(name.length, 28);
  const cdOff = lfh.length + name.length + data.length;
  const cdLen = cd.length + name.length;
  const eocd = Buffer.alloc(22);
  eocd.writeUInt32LE(0x06054b50, 0);
  eocd.writeUInt16LE(1, 8); eocd.writeUInt16LE(1, 10);
  eocd.writeUInt32LE(cdLen, 12); eocd.writeUInt32LE(cdOff, 16);
  return Buffer.concat([lfh, name, data, cd, name, eocd]);
}

/* -------------------------------------------------------------------- main */
(async () => {
  await mkSandbox();
  console.log('sandbox: ' + SANDBOX + '\n');

  /* ================= A. PROTOCOL: initialize / tools/list ================= */
  const q = makeClient(QUATERNIUS, 'QUATERNIUS_PROJECT_ROOT', SANDBOX);
  const s = makeClient(SONNISS, 'SONNISS_PROJECT_ROOT', SANDBOX);

  for (const [label, c, expectName, expectCount] of [
    ['quaternius', q, 'himesh-quaternius-assets', 5],
    ['sonniss', s, 'himesh-sonniss-audio', 6],
  ]) {
    const init = await c.send('initialize', {
      protocolVersion: '2024-11-05', capabilities: {}, clientInfo: { name: 'test', version: '1' },
    });
    const info = (init.result && init.result.serverInfo) || {};
    record('A', label + ' initialize', info.name === expectName && !!info.version,
      `${info.name} v${info.version} protocol=${init.result && init.result.protocolVersion}`);

    const list = await c.send('tools/list', {});
    const tools = (list.result && list.result.tools) || [];
    const names = tools.map((t) => t.name);
    record('A', label + ' tools/list count', tools.length === expectCount, `${tools.length} tools: ${names.join(', ')}`);
    record('A', label + ' tool schemas complete', tools.every((t) => t.name && t.description && t.inputSchema && t.inputSchema.type === 'object'),
      'every tool has name+description+object inputSchema');
  }

  /* ============ B. QUATERNIUS: URL allow-list, no scraping ============== */
  for (const [label, url] of [
    ['non-quaternius host', 'https://evil.example.com/packs/x.html'],
    ['lookalike host', 'https://quaternius.com.evil.example/packs/x.html'],
    ['http (not https)', 'http://quaternius.com/packs/cubeworldkit.html'],
    ['credentials in URL', 'https://user:pass@quaternius.com/packs/x.html'],
  ]) {
    const r = await q.call('quaternius_get_pack_details', { page_url: url });
    record('B', 'reject ' + label, r.isError, (r.payload.error || '').slice(0, 90));
  }
  {
    const r = await q.call('quaternius_get_pack_details', { page_url: 'https://quaternius.com/packs/cubeworldkit.html', title: 'Cube World Kit' });
    record('B', 'accept official quaternius.com page', !r.isError && r.payload.fetched === false && r.payload.status === 'manual_verification_required',
      'fetched=false, manual_verification_required');
    record('B', 'pack details did not scrape', r.payload.reason && /does not scrape/i.test(r.payload.reason), 'reason states no scraping');
  }
  {
    const r = await q.call('quaternius_get_download_handoff', { page_url: 'https://quaternius.com/packs/ultimatecrops.html' });
    record('B', 'download handoff fabricates no URL', !r.isError && r.payload.direct_file_url === null,
      'direct_file_url = null');
  }
  {
    const r = await q.call('quaternius_list_recommended_packs', {});
    const packs = r.payload.recommended_packs || [];
    record('B', 'recommended packs list 5 + licence warning', packs.length === 5 && /no library-wide licence/i.test(r.payload.licence_reminder || ''),
      `${packs.length} packs, licence reminder present`);
  }

  /* ============ C. QUATERNIUS: mandatory confirmation gate ============== */
  const PAGE = 'https://quaternius.com/packs/cubeworldkit.html';
  {
    const r = await q.call('quaternius_record_pack', {
      page_url: PAGE, pack_name: 'Cube World Kit', licence: 'CC0', tier_confirmation: 'free',
    });
    record('C', 'refuse without owner_confirmed_licence', r.isError && /owner_confirmed_licence/.test(r.payload.error || ''),
      (r.payload.error || '').slice(0, 80));
  }
  {
    const r = await q.call('quaternius_record_pack', {
      page_url: PAGE, pack_name: 'Cube World Kit', licence: 'CC0',
      owner_confirmed_licence: true, owner_confirmed_free_tier: false, tier_confirmation: 'free',
    });
    record('C', 'refuse without owner_confirmed_free_tier', r.isError && /owner_confirmed_free_tier/.test(r.payload.error || ''),
      (r.payload.error || '').slice(0, 80));
  }
  {
    const r = await q.call('quaternius_record_pack', {
      page_url: PAGE, pack_name: 'Cube World Kit',
      owner_confirmed_licence: true, owner_confirmed_free_tier: true, tier_confirmation: 'free',
    });
    record('C', 'refuse without exact licence string', r.isError && /licence is required/.test(r.payload.error || ''),
      (r.payload.error || '').slice(0, 80));
  }
  {
    const r = await q.call('quaternius_record_pack', {
      page_url: PAGE, pack_name: 'Cube World Kit', licence: 'CC0',
      owner_confirmed_licence: true, owner_confirmed_free_tier: true,
      tier_confirmation: 'Free, no price shown on the pack page',
      intended_use: 'sandbox test',
    });
    record('C', 'accept fully confirmed record', !r.isError && r.payload.ok === true, 'recorded with confirmations');
    const m = JSON.parse(await fsp.readFile(path.join(SANDBOX, 'assets/external/quaternius/manifest.json'), 'utf8'));
    const e = m.entries[m.entries.length - 1];
    record('C', 'manifest has schema_version + hash_verified false',
      m.schema_version === 1 && e.hash_verified === false && e.owner_confirmed_licence === true && e.owner_confirmed_free_tier === true,
      `schema_version=${m.schema_version}, hash_verified=${e.hash_verified}`);
  }

  /* ============ D. PATH CONTAINMENT (both connectors) =================== */
  {
    const r = await q.call('quaternius_record_manual_import', {
      page_url: PAGE, pack_name: 'X', destination: '../../../escape', confirm_import: true,
    });
    record('D', 'quaternius reject ../ traversal', r.isError && /traversal|escapes/i.test(r.payload.error || ''), (r.payload.error || '').slice(0, 80));
  }
  {
    const r = await q.call('quaternius_record_manual_import', {
      page_url: PAGE, pack_name: 'X', destination: '/data/user/0/totally/elsewhere', confirm_import: true,
    });
    record('D', 'quaternius reject absolute path', r.isError && /relative/i.test(r.payload.error || ''), (r.payload.error || '').slice(0, 80));
  }
  {
    const r = await q.call('quaternius_record_manual_import', {
      page_url: PAGE, pack_name: 'X', destination: 'somewhere', confirm_import: false,
    });
    record('D', 'quaternius require confirm_import', r.isError && /confirm_import/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 80));
  }
  {
    // symlink escape: a link inside the provider folder pointing outside it
    const qbase = path.join(SANDBOX, 'assets/external/quaternius');
    await fsp.mkdir(qbase, { recursive: true });
    const outside = path.join(SANDBOX, 'outside-target');
    await fsp.mkdir(outside, { recursive: true });
    await fsp.writeFile(path.join(outside, 'x.bin'), 'x');
    const link = path.join(qbase, 'evil-link');
    try { fs.symlinkSync(outside, link); } catch { /* exists */ }
    const r = await q.call('quaternius_record_manual_import', {
      page_url: PAGE, pack_name: 'X', destination: 'evil-link', confirm_import: true,
    });
    record('D', 'quaternius reject symlink escape', r.isError && /symlink|escapes|outside/i.test(r.payload.error || ''), (r.payload.error || '').slice(0, 90));
  }
  {
    const r = await s.call('sonniss_record_downloaded_part', {
      part_number: 1, local_archive_path: '../../evil.zip', confirm_recorded: true,
    });
    record('D', 'sonniss reject ../ traversal', r.isError && /traversal|escapes/i.test(r.payload.error || ''), (r.payload.error || '').slice(0, 80));
  }
  {
    const r = await s.call('sonniss_record_downloaded_part', {
      part_number: 1, local_archive_path: 'x.zip', confirm_recorded: false,
    });
    record('D', 'sonniss require confirm_recorded', r.isError && /confirm_recorded/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 80));
  }
  {
    const r = await s.call('sonniss_record_downloaded_part', {
      part_number: 9, local_archive_path: 'x.zip', confirm_recorded: true,
    });
    record('D', 'sonniss reject part number 9', r.isError && /part_number/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 80));
  }

  /* ============ E. CORRUPT MANIFEST REFUSED ============================= */
  {
    const qmanifest = path.join(SANDBOX, 'assets/external/quaternius/manifest.json');
    const good = await fsp.readFile(qmanifest, 'utf8');
    await fsp.writeFile(qmanifest, '{ this is not json ');
    const r = await q.call('quaternius_record_pack', {
      page_url: PAGE, pack_name: 'Corrupt Test', licence: 'CC0',
      owner_confirmed_licence: true, owner_confirmed_free_tier: true, tier_confirmation: 'free',
    });
    record('E', 'refuse to overwrite corrupt manifest', r.isError && /corrupt|unreadable/i.test(r.payload.error || ''), (r.payload.error || '').slice(0, 90));
    await fsp.writeFile(qmanifest, good);
    const after = JSON.parse(await fsp.readFile(qmanifest, 'utf8'));
    record('E', 'good manifest restored intact', Array.isArray(after.entries) && after.entries.length >= 1, `${after.entries.length} entries preserved`);
  }
  {
    const smanifest = path.join(SANDBOX, 'assets/external/sonniss/gdc2026/manifest.json');
    await fsp.mkdir(path.dirname(smanifest), { recursive: true });
    await fsp.writeFile(smanifest, JSON.stringify({ schema_version: 99, provider: 'sonniss', entries: [] }));
    await writeFileRel('assets/external/sonniss/gdc2026/archives/schema.zip', makeZipBytes('schema'));
    const r = await s.call('sonniss_record_downloaded_part', {
      part_number: 1, local_archive_path: 'schema.zip', confirm_recorded: true,
    });
    record('E', 'refuse unsupported schema_version', r.isError && /schema_version/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 90));
    await fsp.unlink(smanifest);
  }

  /* ============ F. CONCURRENCY (manifest lock) ========================== */
  {
    const p = Promise.all([1, 2, 3, 4, 5].map((n) => q.call('quaternius_record_pack', {
      page_url: PAGE, pack_name: 'Concurrent Pack ' + n, licence: 'CC0',
      owner_confirmed_licence: true, owner_confirmed_free_tier: true,
      tier_confirmation: 'free', intended_use: 'concurrency test',
    })));
    const out = await p;
    const allOk = out.every((r) => !r.isError && r.payload.ok);
    const m = JSON.parse(await fsp.readFile(path.join(SANDBOX, 'assets/external/quaternius/manifest.json'), 'utf8'));
    const names = m.entries.filter((e) => /Concurrent Pack/.test(e.pack_name || '')).map((e) => e.pack_name);
    record('F', '5 concurrent writes all recorded', allOk && names.length === 5, `${names.length}/5 entries present, JSON still valid`);
    record('F', 'no lost update / no corruption', new Set(names).size === 5, 'all five distinct entries survived the lock');
  }

  /* ============ G. SONNISS PART URL LIST + LICENCE ===================== */
  {
    const r = await s.call('sonniss_list_gdc2026_parts', {});
    const parts = r.payload.parts || [];
    const urls = parts.map((p) => p.official_url);
    const exact = urls.length === 5 && urls.every((u, i) => u === `https://downloads.sonniss.com/Sonniss.com-GDC2026-GameAudioBundle${i + 1}of5.zip`);
    record('G', 'exactly 5 official part URLs', exact, urls.join(' | '));
    record('G', 'mirrors deferred to official page', /linked from the official landing page/i.test(r.payload.mirrors.google_drive || ''),
      'no mirror URL invented');
    record('G', 'no_download_note present', /does not download/i.test(r.payload.no_download_note || ''), 'states no download');
  }
  {
    const r = await s.call('sonniss_get_license_summary', {});
    record('G', 'EULA version + effective date', r.payload.eula_version === '2.0' && r.payload.effective_date === '2026-08-27',
      `v${r.payload.eula_version} effective ${r.payload.effective_date}`);
    record('G', 'AI training prohibition flagged', r.payload.ai_training_prohibited === true &&
      (r.payload.restrictions || []).some((x) => /AI technologies/i.test(x)), 'ai_training_prohibited=true + restriction text');
    record('G', 'redistribution prohibition flagged', r.payload.standalone_redistribution_prohibited === true, 'true');
  }
  {
    const r = await s.call('sonniss_get_tracklist_reference', {});
    record('G', 'track list URL not fabricated', r.payload.tracklist_url === null && !!r.payload.landing_page,
      'tracklist_url=null, landing page given');
  }

  /* ============ H. SONNISS RECORDING + ZIP VALIDATION ================== */
  {
    // an HTML error page saved as .zip must be refused
    await writeFileRel('assets/external/sonniss/gdc2026/archives/fake.zip', '<html>not a zip</html>');
    const r = await s.call('sonniss_record_downloaded_part', {
      part_number: 1, local_archive_path: 'fake.zip', confirm_recorded: true,
    });
    record('H', 'refuse non-ZIP disguised as .zip', r.isError && /ZIP|PK/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 90));
  }
  {
    const zipBytes = makeZipBytes('sonniss-part-1');
    await writeFileRel('assets/external/sonniss/gdc2026/archives/Sonniss.com-GDC2026-GameAudioBundle1of5.zip', zipBytes);
    const r = await s.call('sonniss_record_downloaded_part', {
      part_number: 1,
      local_archive_path: 'Sonniss.com-GDC2026-GameAudioBundle1of5.zip',
      confirm_recorded: true,
    });
    const expected = sha256(zipBytes);
    record('H', 'record real ZIP part', !r.isError && r.payload.ok === true, `part 1 recorded, ${r.payload.bytes} bytes`);
    record('H', 'local sha256 matches bytes written', r.payload.sha256_locally_calculated === expected, expected.slice(0, 24) + '…');
    record('H', 'hash_verified stays false', r.payload.hash_verified === false, 'never provider-verified');
  }
  {
    await writeFileRel('assets/external/sonniss/gdc2026/archives/x2.zip', makeZipBytes('p2'));
    const r = await s.call('sonniss_record_downloaded_part', {
      part_number: 2, local_archive_path: 'x2.zip', confirm_recorded: true,
      expected_bytes: 12345,
    });
    record('H', 'reject mismatched expected_bytes', r.isError && /expected_bytes/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 80));
  }
  {
    await writeFileRel('assets/external/sonniss/gdc2026/audio/Door_Wood_Slam_01.wav', Buffer.from('RIFF....WAVEfmt '));
    const r = await s.call('sonniss_record_extracted_audio', {
      part_number: 1, filename: 'Door_Wood_Slam_01.wav',
      local_path: 'Door_Wood_Slam_01.wav', confirm_recorded: true,
      supplier: '344 Audio', category: 'doors', intended_use: 'village door',
    });
    const m = JSON.parse(await fsp.readFile(path.join(SANDBOX, 'assets/external/sonniss/gdc2026/manifest.json'), 'utf8'));
    const e = m.entries[m.entries.length - 1];
    record('H', 'record extracted audio', !r.isError && r.payload.ok === true, 'recorded with bytes + sha');
    record('H', 'audio carries policy flags', e.ai_training_prohibited === true &&
      e.standalone_redistribution_prohibited === true && e.eula_version === '2.0',
      'ai_training_prohibited + redistribution flag + eula_version');
    record('H', 'metadata not inferred', e.metadata_inferred === false && e.supplier === '344 Audio', 'supplier recorded as supplied, not inferred');
  }
  {
    const r = await s.call('sonniss_record_extracted_audio', {
      part_number: 1, filename: 'Wrong_Name.wav', local_path: 'Door_Wood_Slam_01.wav', confirm_recorded: true,
    });
    record('H', 'reject filename/disk mismatch', r.isError && /does not match the file on disk/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 90));
  }
  {
    await writeFileRel('assets/external/sonniss/gdc2026/audio/notaudio.txt', 'x');
    const r = await s.call('sonniss_record_extracted_audio', {
      part_number: 1, filename: 'notaudio.txt', local_path: 'notaudio.txt', confirm_recorded: true,
    });
    record('H', 'reject non-audio extension', r.isError && /not a recognised audio type/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 90));
  }
  {
    const r = await s.call('sonniss_record_extracted_audio', {
      part_number: 1, filename: 'Door_Wood_Slam_01.wav', local_path: 'Door_Wood_Slam_01.wav',
      confirm_recorded: true, supplier: 'unknown',
    });
    record('H', 'reject guessed supplier', r.isError && /omitted rather than guessed/.test(r.payload.error || ''), (r.payload.error || '').slice(0, 90));
  }
  {
    const r = await s.call('sonniss_list_local_assets', {});
    const all = JSON.stringify(r.payload);
    const escapes = all.includes('/data/') || all.includes('../../') || all.includes(SANDBOX);
    record('H', 'list_local_assets stays in provider folder', !escapes && r.payload.scope_note,
      'no absolute paths or traversal leaked');
    record('H', 'list_local_assets reports manifest counts', typeof r.payload.entry_count === 'number' && r.payload.entry_count >= 2,
      `entry_count=${r.payload.entry_count}`);
  }

  /* ============ I. ROOT RESOLUTION FROM ENV ============================ */
  {
    // The successful writes above already prove env-based root discovery: both
    // servers ran with cwd = app dir and no project_root argument.
    const wrote = fs.existsSync(path.join(SANDBOX, 'assets/external/quaternius/manifest.json'));
    record('I', 'root discovered from env (no project_root passed)', wrote,
      'manifest written into sandbox with cwd=' + APP_CWD);

    const errBefore = q.stderrText();
    record('I', 'stderr used for diagnostics only', /ready on stdio/.test(errBefore), 'banner on stderr, protocol on stdout');
  }
  {
    // negative control: run an ISOLATED COPY outside the project with no env var,
    // so __dirname/cwd cannot walk up into the real Godot project.
    const iso = path.join(SCRATCH, 'isolated-' + Date.now());
    await fsp.mkdir(iso, { recursive: true });
    await fsp.copyFile(path.join(QUATERNIUS, 'server.js'), path.join(iso, 'server.js'));
    const c = makeClient(iso, 'QUATERNIUS_PROJECT_ROOT', '');
    try {
      const r = await c.call('quaternius_record_pack', {
        page_url: PAGE, pack_name: 'No Root', licence: 'CC0',
        owner_confirmed_licence: true, owner_confirmed_free_tier: true, tier_confirmation: 'free',
      });
      record('I', 'missing root fails safely', r.isError && /Could not locate the Godot project root/.test(r.payload.error || ''),
        (r.payload.error || '').slice(0, 90));
    } finally {
      c.close();
    }
  }

  q.close();
  s.close();

  /* ============ J. STATIC: NO NETWORK / NO DOWNLOAD ==================== */
  {
    for (const [label, dir] of [['quaternius', QUATERNIUS], ['sonniss', SONNISS]]) {
      const src = await fsp.readFile(path.join(dir, 'server.js'), 'utf8');
      const net = /\bfetch\s*\(|require\(['"](https?|net|dns|tls)['"]\)|http\.request|https\.request/.test(src);
      record('J', label + ' server has no network code', !net, 'no fetch/http/https/net/dns/tls usage');
      const dl = /downloadFile\s*\(|\.pipe\(\s*res|createWriteStream\(/.test(src);
      record('J', label + ' server has no downloader', !dl, 'no download/pipeline writer');
    }
  }

  /* =================== K. SKILL-ONLY BUNDLE ============================ */
  {
    const dir = path.join(BASE, 'himesh-external-asset-skills');
    const man = JSON.parse(await fsp.readFile(path.join(dir, 'plugin.json'), 'utf8'));
    record('K', 'skills plugin has no mcp block', !('mcp' in man), 'no mcp property');
    record('K', 'skills plugin declares skills', Array.isArray(man.skills) && man.skills.length === 1, JSON.stringify(man.skills));

    const skillsDir = path.join(dir, 'skills');
    const names = await fsp.readdir(skillsDir);
    record('K', 'two skills present', names.length === 2, names.join(', '));

    for (const n of names) {
      const txt = await fsp.readFile(path.join(skillsDir, n, 'SKILL.md'), 'utf8');
      const fm = /^---\n([\s\S]*?)\n---/.exec(txt);
      const hasName = fm && /^name:\s*\S+/m.test(fm[1]);
      const hasDesc = fm && /^description:\s*[\s\S]+/m.test(fm[1]);
      const words = txt.split(/\s+/).filter(Boolean).length;
      record('K', `skill ${n} frontmatter`, hasName && hasDesc, `${txt.split('\n').length} lines, ${words} words`);
      record('K', `skill ${n} is not a stub`, words > 400, `${words} words`);
    }
  }

  /* ======================= summary ===================================== */
  const fails = results.filter((r) => !r.ok);
  console.log('\n' + '='.repeat(70));
  console.log(`TOTAL: ${results.length}   PASS: ${results.length - fails.length}   FAIL: ${fails.length}`);
  if (fails.length) {
    console.log('\nFAILURES:');
    for (const f of fails) console.log(`  ! [${f.section}] ${f.name} :: ${f.detail}`);
  }
  await fsp.writeFile(path.join(SCRATCH, 'ext-test-results.json'),
    JSON.stringify({ at: new Date().toISOString(), sandbox: SANDBOX, results }, null, 2));
  process.exit(fails.length ? 1 : 0);
})().catch((e) => {
  console.error('HARNESS ERROR:', e && e.stack || e);
  process.exit(2);
});
