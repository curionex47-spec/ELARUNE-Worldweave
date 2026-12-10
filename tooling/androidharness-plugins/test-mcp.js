#!/usr/bin/env node
/*
 * MCP stdio probe / integration test for the three asset connectors.
 *
 * Usage: node test-mcp.js <polyhaven|ambientcg|kenney|all>
 *
 * Spawns each server exactly as AndroidHarness would (node <server.js>), speaks
 * JSON-RPC 2.0 over newline-delimited stdio, and reports real results.
 * Nothing is mocked: every API call and download is live.
 */
'use strict';

const { spawn } = require('child_process');
const path = require('path');
const fs = require('fs');

const ROOT = path.resolve(__dirname, '..', '..');
const SERVERS = {
  polyhaven: path.join(__dirname, 'himesh-polyhaven-assets', 'server.js'),
  ambientcg: path.join(__dirname, 'himesh-ambientcg-assets', 'server.js'),
  kenney: path.join(__dirname, 'himesh-kenney-assets', 'server.js'),
};

const results = [];

function record(provider, step, ok, detail, blocked = false) {
  results.push({ provider, step, ok, detail, blocked });
  const tag = blocked ? 'BLOCKED' : (ok ? 'PASS' : 'FAIL');
  console.log(`  ${tag}  ${step}${detail ? ' — ' + detail : ''}`);
}

// On Android, process.execPath is the dynamic linker (/apex/.../linker64), not node.
// Spawn the real node binary via argv0, falling back to PATH resolution.
const NODE_BIN = (() => {
  try { if (process.argv0 && fs.existsSync(process.argv0)) return process.argv0; } catch { /* ignore */ }
  return 'node';
})();

function createClient(serverPath) {
  const child = spawn(NODE_BIN, [serverPath], {
    stdio: ['pipe', 'pipe', 'pipe'],
    cwd: ROOT,
    env: { ...process.env },
  });

  let buf = '';
  const pending = new Map();
  let nextId = 1;
  let stderrTail = '';

  child.stdout.setEncoding('utf8');
  child.stdout.on('data', (d) => {
    buf += d;
    let i;
    while ((i = buf.indexOf('\n')) >= 0) {
      const line = buf.slice(0, i);
      buf = buf.slice(i + 1);
      if (!line.trim()) continue;
      let msg;
      try { msg = JSON.parse(line); }
      catch { console.log('  [probe] non-JSON on stdout (protocol violation): ' + line.slice(0, 160)); continue; }
      if (msg.id !== undefined && pending.has(msg.id)) {
        pending.get(msg.id)(msg);
        pending.delete(msg.id);
      }
    }
  });
  child.stderr.setEncoding('utf8');
  child.stderr.on('data', (d) => { stderrTail = (stderrTail + d).slice(-2000); });

  // The child's stdin pipe closes if it exits early; never crash the probe on EPIPE.
  child.stdin.on('error', () => {});
  child.on('error', (e) => { stderrTail += '\nspawn error: ' + e.message; });
  child.on('exit', (code) => {
    for (const [, resolve] of pending) {
      resolve({ error: { code: -32000, message: `server exited (code ${code}) — stderr: ${stderrTail.slice(-400)}` } });
    }
    pending.clear();
  });

  return {
    request(method, params) {
      const id = nextId++;
      const payload = { jsonrpc: '2.0', id, method };
      if (params !== undefined) payload.params = params;
      return new Promise((resolve, reject) => {
        const timer = setTimeout(() => reject(new Error(`timeout waiting for ${method}`)), 180000);
        pending.set(id, (m) => { clearTimeout(timer); resolve(m); });
        child.stdin.write(JSON.stringify(payload) + '\n');
      });
    },
    notify(method, params) {
      child.stdin.write(JSON.stringify({ jsonrpc: '2.0', method, params }) + '\n');
    },
    async callTool(name, args) {
      const res = await this.request('tools/call', { name, arguments: args });
      if (res.error) return { isError: true, error: res.error.message, data: null };
      const c = res.result && res.result.content && res.result.content[0];
      let data = null;
      try { data = JSON.parse(c.text); } catch { data = c && c.text; }
      return { isError: !!(res.result && res.result.isError), data, raw: res.result };
    },
    stderr() { return stderrTail; },
    close() { try { child.stdin.end(); } catch { /* noop */ } child.kill(); },
  };
}

function firstText(t) { return typeof t === 'string' ? t.slice(0, 200) : JSON.stringify(t).slice(0, 200); }

/* ------------------------------------------------------------- POLY HAVEN */
async function testPolyhaven() {
  console.log('\n=== POLY HAVEN (api.polyhaven.com) ===');
  const c = createClient(SERVERS.polyhaven);
  try {
    const init = await c.request('initialize', {
      protocolVersion: '2024-11-05',
      capabilities: {},
      clientInfo: { name: 'androidharness-probe', version: '1.0.0' },
    });
    record('polyhaven', 'initialize handshake', init.result && init.result.serverInfo && init.result.serverInfo.name === 'himesh-polyhaven-assets',
      init.result && init.result.protocolVersion);
    c.notify('notifications/initialized', {});

    const list = await c.request('tools/list', {});
    const names = (list.result.tools || []).map((t) => t.name);
    record('polyhaven', 'tools/list exposes 5 provider-prefixed tools',
      names.length === 5 && names.every((n) => n.startsWith('polyhaven_')), names.join(', '));

    const search = await c.callTool('polyhaven_search_assets', { query: 'wood', type: 'textures', limit: 3 });
    const assets = (search.data && search.data.assets) || [];
    record('polyhaven', 'search (live API)', !search.isError && assets.length > 0,
      `${assets.length} hits, first=${assets[0] && assets[0].id}`);

    const id = assets[0] && assets[0].id;
    const detail = await c.callTool('polyhaven_get_asset', { asset_id: id });
    record('polyhaven', 'metadata lookup', !detail.isError && !!detail.data.asset.id,
      `${detail.data && detail.data.asset && detail.data.asset.name}`);

    const opts = await c.callTool('polyhaven_get_download_options', { asset_id: id });
    const variants = (opts.data && opts.data.variants) || [];
    record('polyhaven', 'download options', !opts.isError && variants.length > 0, `${variants.length} variants`);

    const rank = (r) => { const m = /^(\d+)k$/i.exec(r); return m ? +m[1] : 9999; };
    const pick = variants
      .filter((v) => /diff|albedo|col/i.test(v.file_kind) && /jpe?g|png/i.test(v.format))
      .sort((a, b) => rank(a.resolution) - rank(b.resolution))[0] || variants[0];

    const dest = `textures/${id}/${id}_${pick.file_kind}_${pick.resolution}.${pick.format}`;

    // guard: traversal must be rejected
    const bad = await c.callTool('polyhaven_download_asset', {
      asset_id: id, file_kind: pick.file_kind, resolution: pick.resolution, format: pick.format,
      destination: '../../../escape.jpg', confirm_download: true,
    });
    record('polyhaven', 'path-traversal guard rejects ../../..', bad.isError === true, firstText(bad.data && bad.data.error));

    // guard: missing confirmation must be rejected
    const noConfirm = await c.callTool('polyhaven_download_asset', {
      asset_id: id, file_kind: pick.file_kind, resolution: pick.resolution, format: pick.format,
      destination: dest,
    });
    record('polyhaven', 'missing confirm_download rejected', noConfirm.isError === true, firstText(noConfirm.data && noConfirm.data.error));

    const dl = await c.callTool('polyhaven_download_asset', {
      asset_id: id, file_kind: pick.file_kind, resolution: pick.resolution, format: pick.format,
      destination: dest, confirm_download: true, overwrite: true,
      intended_use: 'connector integration test',
    });
    const file = path.join(ROOT, dl.data.local_path || '');
    const exists = dl.data && dl.data.local_path ? fs.existsSync(file) : false;
    record('polyhaven', 'confirmed download to assets/external/polyhaven',
      !dl.isError && exists, dl.isError ? firstText(dl.data.error) : `${dl.data.bytes} B, md5 verified=${dl.data.hash_verified}, ${dl.data.local_path}`);
    record('polyhaven', 'MD5 hash verified against API', dl.data && dl.data.hash_verified === true, dl.data && dl.data.md5);

    const manifest = path.join(ROOT, 'assets', 'external', 'polyhaven', 'manifest.json');
    record('polyhaven', 'provenance manifest written', fs.existsSync(manifest), manifest.replace(ROOT + '/', ''));
  } catch (e) {
    record('polyhaven', 'exception', false, e.message);
  } finally {
    c.close();
  }
}

/* -------------------------------------------------------------- AMBIENTCG */
async function testAmbientcg() {
  console.log('\n=== ambientCG (ambientCG.com/api/v3) ===');
  const c = createClient(SERVERS.ambientcg);
  try {
    const init = await c.request('initialize', {
      protocolVersion: '2024-11-05', capabilities: {},
      clientInfo: { name: 'androidharness-probe', version: '1.0.0' },
    });
    record('ambientcg', 'initialize handshake', init.result && init.result.serverInfo && init.result.serverInfo.name === 'himesh-ambientcg-assets',
      init.result && init.result.protocolVersion);
    c.notify('notifications/initialized', {});

    const list = await c.request('tools/list', {});
    const names = (list.result.tools || []).map((t) => t.name);
    record('ambientcg', 'tools/list exposes 6 provider-prefixed tools',
      names.length === 6 && names.every((n) => n.startsWith('ambientcg_')), names.join(', '));

    const search = await c.callTool('ambientcg_search_assets', { q: 'wood', limit: 3 });
    const assets = (search.data && search.data.assets) || [];
    record('ambientcg', 'search (live API)', !search.isError && assets.length > 0,
      `${assets.length} hits, total=${search.data.total_results}, first=${assets[0] && assets[0].id}`);

    const id = assets[0] && assets[0].id;
    const detail = await c.callTool('ambientcg_get_asset', { asset_id: id });
    record('ambientcg', 'metadata lookup', !detail.isError && detail.data.asset && detail.data.asset.id === id,
      `${detail.data && detail.data.asset && detail.data.asset.title}`);

    const opts = await c.callTool('ambientcg_get_download_options', { asset_id: id });
    const variants = (opts.data && opts.data.variants) || [];
    record('ambientcg', 'download options', !opts.isError && variants.length > 0, `${variants.length} variants`);

    const pick = variants.find((v) => /1K-JPG/i.test(v.attributes)) || variants[0];

    const bad = await c.callTool('ambientcg_download_asset', {
      asset_id: id, attributes: pick.attributes, destination: '../escape.zip', confirm_download: true,
    });
    record('ambientcg', 'path-traversal guard rejects ../', bad.isError === true, firstText(bad.data && bad.data.error));

    const dl = await c.callTool('ambientcg_download_asset', {
      asset_id: id, attributes: pick.attributes,
      destination: `materials/${id}/${id}_${pick.attributes}.zip`,
      confirm_download: true, overwrite: true, intended_use: 'connector integration test',
    });
    const exists = dl.data && dl.data.local_path ? fs.existsSync(path.join(ROOT, dl.data.local_path)) : false;
    record('ambientcg', 'confirmed download to assets/external/ambientcg',
      !dl.isError && exists, dl.isError ? firstText(dl.data.error) : `${dl.data.bytes} B, ${dl.data.local_path}`);
    record('ambientcg', 'sha256 recorded (API publishes no hash)', !!(dl.data && dl.data.sha256), dl.data && dl.data.sha256);

    const cats = await c.callTool('ambientcg_list_categories', {});
    record('ambientcg', 'categories endpoint', !cats.isError && cats.data.count > 0, `${cats.data && cats.data.count} categories`);

    const cols = await c.callTool('ambientcg_list_collections', { limit: 5 });
    record('ambientcg', 'collections endpoint', !cols.isError && cols.data.returned > 0, `${cols.data && cols.data.total} total`);

    const manifest = path.join(ROOT, 'assets', 'external', 'ambientcg', 'manifest.json');
    record('ambientcg', 'provenance manifest written', fs.existsSync(manifest), manifest.replace(ROOT + '/', ''));
  } catch (e) {
    record('ambientcg', 'exception', false, e.message);
  } finally {
    c.close();
  }
}

/* ------------------------------------------------------------------ KENNEY */
async function testKenney() {
  console.log('\n=== KENNEY (official catalogue, no public API) ===');
  const c = createClient(SERVERS.kenney);
  try {
    const init = await c.request('initialize', {
      protocolVersion: '2024-11-05', capabilities: {},
      clientInfo: { name: 'androidharness-probe', version: '1.0.0' },
    });
    record('kenney', 'initialize handshake', init.result && init.result.serverInfo && init.result.serverInfo.name === 'himesh-kenney-assets',
      init.result && init.result.protocolVersion);
    c.notify('notifications/initialized', {});

    const list = await c.request('tools/list', {});
    const names = (list.result.tools || []).map((t) => t.name);
    record('kenney', 'tools/list exposes 5 provider-prefixed tools',
      names.length === 5 && names.every((n) => n.startsWith('kenney_')), names.join(', '));
    const search = await c.callTool('kenney_search_packs', { query: 'village props', category: '3D' });
    record('kenney', 'catalogue discovery returns official URL',
      !search.isError && search.data.status === 'catalogue_discovery_only' && !!search.data.catalogue_url,
      `${search.data && search.data.catalogue_url}`);

    const detail = await c.callTool('kenney_get_pack_details', {
      page_url: 'https://kenney.nl/assets',
      title: 'Catalogue root (probe)', licence: 'CC0 1.0 (Kenney game assets)',
    });
    record('kenney', 'pack details handoff (honest, unfetched)',
      !detail.isError && detail.data.status === 'manual_verification_required' && detail.data.fetched === false,
      detail.data && detail.data.reason && detail.data.reason.slice(0, 60));

    const link = await c.callTool('kenney_get_download_link', { page_url: 'https://kenney.nl/assets' });
    record('kenney', 'download-link tool refuses to scrape',
      !link.isError && link.data.status === 'manual_official_link_handoff_required' && link.data.automated_extraction === false,
      'manual handoff');

    const noOwner = await c.callTool('kenney_download_pack', {
      download_url: 'https://kenney.nl/media/probe.zip', pack_name: 'probe',
      destination: 'packs/probe.zip', confirm_download: true,
    });
    record('kenney', 'missing owner_confirmed_free rejected', noOwner.isError === true, firstText(noOwner.data && noOwner.data.error));

    const badHost = await c.callTool('kenney_download_pack', {
      download_url: 'https://example.com/pack.zip', pack_name: 'probe',
      destination: 'packs/probe.zip', confirm_download: true,
      owner_confirmed_free: true, price_confirmation: 'probe: free (synthetic test input)',
    });
    record('kenney', 'non-kenney host rejected', badHost.isError === true, firstText(badHost.data && badHost.data.error));

    const allInOne = await c.callTool('kenney_download_pack', {
      download_url: 'https://kenney.nl/media/all-in-1.zip', pack_name: 'All-in-1 Bundle',
      destination: 'packs/all-in-1.zip', confirm_download: true,
      owner_confirmed_free: true, price_confirmation: 'probe: synthetic test input',
    });
    record('kenney', 'paid All-in-1 bundle refused', allInOne.isError === true, firstText(allInOne.data && allInOne.data.error));

    const rec = await c.callTool('kenney_record_license', {
      pack_name: 'Probe pack (no download)',
      page_url: 'https://kenney.nl/assets',
      licence: 'CC0 1.0 Universal',
      notes: 'Integration probe record; no files downloaded.',
      project_root: ROOT,
    });
    const manifest = path.join(ROOT, 'assets', 'external', 'kenney', 'manifest.json');
    record('kenney', 'licence/provenance record written', !rec.isError && fs.existsSync(manifest),
      rec.isError ? firstText(rec.data.error) : manifest.replace(ROOT + '/', ''));
    record('kenney', 'actual pack download', false,
      'BLOCKED BY POLICY — no official link can be obtained without fetching /assets/, which kenney.nl/robots.txt disallows. Manual official-link handoff required.', true);
  } catch (e) {
    record('kenney', 'exception', false, e.message);
  } finally {
    c.close();
  }
}

/* ------------------------------------------------------------------- main */
(async () => {
  const which = (process.argv[2] || 'all').toLowerCase();
  console.log('Project root:', ROOT);
  console.log('Node binary   :', NODE_BIN, '(', process.version, ')');
  if (which === 'polyhaven' || which === 'all') await testPolyhaven();
  if (which === 'ambientcg' || which === 'all') await testAmbientcg();
  if (which === 'kenney' || which === 'all') await testKenney();

  const blocked = results.filter((r) => r.blocked).length;
  const pass = results.filter((r) => r.ok && !r.blocked).length;
  const fail = results.filter((r) => !r.ok && !r.blocked).length;
  console.log(`\nSUMMARY: ${pass} passed, ${fail} failed, ${blocked} blocked by policy, ${results.length} checks`);
  const failed = results.filter((r) => !r.ok && !r.blocked);
  if (failed.length) {
    console.log('FAILED CHECKS:');
    for (const f of failed) console.log(` - [${f.provider}] ${f.step}: ${f.detail}`);
  }
  fs.writeFileSync(path.join(__dirname, 'test-results.json'), JSON.stringify({ at: new Date().toISOString(), root: ROOT, results }, null, 2));
  process.exit(failed.length ? 1 : 0);
})();
