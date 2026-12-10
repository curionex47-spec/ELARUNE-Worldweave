#!/usr/bin/env node
/*
 * Hardening test suite — exercises the real guard code exported by each server.
 *
 * Classification of every check is recorded so nothing is overstated:
 *   [MOCK]  uses an injected fetchImpl; no network
 *   [LOCAL] uses the real filesystem in a throwaway sandbox
 *   [PROC]  spawns the real server over stdio
 *   [LIVE]  would touch a real provider (none in this file)
 *
 * Usage: node test-hardening.js
 */
'use strict';

const fs = require('fs');
const fsp = fs.promises;
const path = require('path');
const os = require('os');
const { spawn } = require('child_process');

const NODE_BIN = (() => {
  try { if (process.argv0 && fs.existsSync(process.argv0)) return process.argv0; } catch { /* ignore */ }
  return 'node';
})();

const HERE = __dirname;
const PROJECT = path.resolve(HERE, '..', '..');
const SANDBOX = path.join(process.env.HARNESS_SCRATCH || os.tmpdir(), 'asset-guard-tests-' + Date.now());

const results = [];
function record(section, name, ok, kind, detail, blocked = false) {
  results.push({ section, name, ok, kind, detail, blocked });
  const tag = blocked ? 'BLOCKED' : (ok ? 'PASS' : 'FAIL');
  console.log(`  ${tag} [${kind}] ${name}${detail ? ' — ' + detail : ''}`);
}

const PH = require(path.join(HERE, 'himesh-polyhaven-assets', 'server.js'))._internals;
const AC = require(path.join(HERE, 'himesh-ambientcg-assets', 'server.js'))._internals;
const KN = require(path.join(HERE, 'himesh-kenney-assets', 'server.js'))._internals;

const ALL = [['polyhaven', PH], ['ambientcg', AC], ['kenney', KN]];

/* ------------------------------------------------------------- fixtures */
const bytes = (n, first = 0x00) => {
  const b = Buffer.alloc(n, first);
  return b;
};
const JPEG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), bytes(64, 0x11)]);
const ZIP = Buffer.concat([Buffer.from([0x50, 0x4b, 0x03, 0x04]), bytes(64, 0x22)]);

const redirect = (loc) => new Response(null, { status: 302, headers: { location: loc } });
const ok200 = (buf, ct = 'application/octet-stream', extra = {}) =>
  new Response(buf, { status: 200, headers: { 'content-type': ct, ...extra } });
const html = () => new Response('<!doctype html><html>error</html>', { status: 200, headers: { 'content-type': 'text/html' } });

function mkFetch(map) {
  return async (url) => {
    const factory = map[url];
    if (!factory) return new Response('not found', { status: 404 });
    return factory();
  };
}

/* --------------------------------------------------------------- setup */
async function setupSandbox() {
  await fsp.mkdir(SANDBOX, { recursive: true });
  await fsp.writeFile(path.join(SANDBOX, 'project.godot'), 'config_version=5\n');
  for (const p of ['polyhaven', 'ambientcg', 'kenney']) {
    await fsp.mkdir(path.join(SANDBOX, 'assets', 'external', p), { recursive: true });
  }
}

/* ============================================================ TEST BLOCKS */
async function testUrlValidation() {
  console.log('\n=== 1. URL / host validation [MOCK] ===');
  const cases = [
    ['https://dl.polyhaven.org/file/x.jpg', true, 'allowed host'],
    ['http://dl.polyhaven.org/file/x.jpg', false, 'http scheme rejected'],
    ['https://user:pass@dl.polyhaven.org/file/x.jpg', false, 'embedded credentials rejected'],
    ['https://evil.example.com/x.jpg', false, 'unapproved host rejected'],
    ['https://dl.polyhaven.org.evil.com/x.jpg', false, 'look-alike host rejected'],
    ['not a url', false, 'malformed URL rejected'],
  ];
  for (const [url, shouldPass, label] of cases) {
    let ok = false; let msg = '';
    try { PH.validateTarget(url); ok = true; } catch (e) { msg = e.message; }
    record('url', label, ok === shouldPass, 'MOCK', ok ? 'accepted' : msg.slice(0, 70));
  }

  // ambientCG: CDN allowed only as a redirect target, never as an initial URL
  let cdnInitialRejected = false;
  try { AC.validateTarget('https://acg-download.struffelproductions.com/file/x.zip'); }
  catch { cdnInitialRejected = true; }
  record('url', 'ambientCG CDN rejected as an initial URL', cdnInitialRejected, 'MOCK', 'initial host list stays strict');

  let cdnRedirectAllowed = false;
  try { AC.validateTarget('https://acg-download.struffelproductions.com/file/x.zip', null, ['ambientcg.com', 'www.ambientcg.com', 'acg-download.struffelproductions.com']); cdnRedirectAllowed = true; }
  catch { /* rejected */ }
  record('url', 'ambientCG CDN allowed as a redirect target', cdnRedirectAllowed, 'MOCK', 'verified 302 target');
}

async function testRedirects() {
  console.log('\n=== 2. Redirect handling [MOCK] ===');
  const A = 'https://dl.polyhaven.org/a.jpg';
  const B = 'https://dl.polyhaven.org/b.jpg';

  // allowed redirect followed, final body returned
  let followed = false;
  try {
    const r = await PH.fetchWithRedirects(A, { fetchImpl: mkFetch({ [A]: () => redirect(B), [B]: () => ok200(JPEG) }) });
    followed = r.finalUrl === B && r.chain.length === 1;
  } catch { /* ignore */ }
  record('redirect', 'allowed same-host redirect followed', followed, 'MOCK', 'chain length 1');

  // redirect to unapproved host must be rejected BEFORE the second request
  let evilBlocked = false; let evilHits = 0;
  const evilTarget = 'https://evil.example.com/x.jpg';
  try {
    await PH.fetchWithRedirects(A, {
      fetchImpl: async (url) => {
        if (url === evilTarget) evilHits++;
        if (url === A) return redirect(evilTarget);
        return ok200(JPEG);
      },
    });
  } catch { evilBlocked = true; }
  record('redirect', 'redirect to unapproved host rejected', evilBlocked && evilHits === 0, 'MOCK',
    evilHits === 0 ? 'second request never made' : 'LEAKED: request reached the unapproved host');

  // redirect loop
  let loopBlocked = false;
  try {
    await PH.fetchWithRedirects(A, { fetchImpl: mkFetch({ [A]: () => redirect(B), [B]: () => redirect(A) }) });
  } catch (e) { loopBlocked = /loop/i.test(e.message); }
  record('redirect', 'redirect loop detected', loopBlocked, 'MOCK', 'A -> B -> A');

  // redirect count limit
  const hops = ['https://dl.polyhaven.org/0', 'https://dl.polyhaven.org/1', 'https://dl.polyhaven.org/2',
    'https://dl.polyhaven.org/3', 'https://dl.polyhaven.org/4', 'https://dl.polyhaven.org/5'];
  const map = {};
  for (let i = 0; i < hops.length - 1; i++) map[hops[i]] = () => redirect(hops[i + 1]);
  map[hops[hops.length - 1]] = () => ok200(JPEG);
  let countBlocked = false;
  try { await PH.fetchWithRedirects(hops[0], { fetchImpl: mkFetch(map) }); }
  catch (e) { countBlocked = /too many redirects/i.test(e.message); }
  record('redirect', 'excessive redirects rejected (limit 3)', countBlocked, 'MOCK', '5-hop chain');

  // redirect without Location
  let noLocationBlocked = false;
  try {
    await PH.fetchWithRedirects(A, { fetchImpl: async () => new Response(null, { status: 302 }) });
  } catch (e) { noLocationBlocked = /Location header/i.test(e.message); }
  record('redirect', 'redirect without Location rejected', noLocationBlocked, 'MOCK', 'no header');
}

async function testContentValidation() {
  console.log('\n=== 3. Content validation & size limits [MOCK + LOCAL] ===');
  const root = SANDBOX;
  const dest = 'textures/t.jpg';
  const abs = await PH.resolveDestination(root, dest);

  // HTML error page masquerading as a file
  let htmlBlocked = false;
  try {
    await PH.downloadFile('https://dl.polyhaven.org/x.jpg', abs, {
      maxBytes: 1024 * 1024, root, expectedKind: 'jpeg', fetchImpl: async () => html(),
    });
  } catch (e) { htmlBlocked = /binary asset|instead of/i.test(e.message); }
  record('content', 'HTML error page rejected', htmlBlocked, 'MOCK', 'text/html');

  // signature mismatch: ZIP bytes where a JPEG was expected
  let sigBlocked = false;
  try {
    await PH.downloadFile('https://dl.polyhaven.org/x.jpg', abs, {
      maxBytes: 1024 * 1024, root, expectedKind: 'jpeg',
      fetchImpl: async () => ok200(ZIP, 'application/octet-stream'),
    });
  } catch (e) { sigBlocked = /signature mismatch/i.test(e.message); }
  record('content', 'ZIP bytes rejected where JPEG expected', sigBlocked, 'MOCK', 'magic-byte check');

  // correct signature accepted
  let sigOk = false;
  try {
    const r = await PH.downloadFile('https://dl.polyhaven.org/x.jpg', abs + '.ok.jpg', {
      maxBytes: 1024 * 1024, root, expectedKind: 'jpeg', overwrite: true,
      fetchImpl: async () => ok200(JPEG, 'image/jpeg', { 'content-length': String(JPEG.length) }),
    });
    sigOk = r.kind === 'jpeg' && fs.existsSync(abs + '.ok.jpg');
  } catch { /* ignore */ }
  record('content', 'valid JPEG accepted and written', sigOk, 'MOCK', 'signature + atomic rename');

  // max_bytes above the 100 MiB ceiling is rejected, not clamped
  let capRejected = false;
  try {
    await PH.downloadFile('https://dl.polyhaven.org/x.jpg', abs, {
      maxBytes: 200 * 1024 * 1024, root, fetchImpl: async () => ok200(JPEG),
    });
  } catch (e) { capRejected = /exceeds the plugin ceiling/i.test(e.message); }
  record('limits', 'max_bytes above 100 MiB rejected (not clamped)', capRejected, 'MOCK', '200 MiB request');

  // streamed overflow with NO content-length header
  let streamBlocked = false;
  try {
    await PH.downloadFile('https://dl.polyhaven.org/big.jpg', abs + '.big.jpg', {
      maxBytes: 1000, root, expectedKind: 'jpeg', overwrite: true,
      fetchImpl: async () => ok200(Buffer.concat([JPEG, bytes(5000, 0x33)])),
    });
  } catch (e) { streamBlocked = /exceeded max_bytes/i.test(e.message); }
  record('limits', 'streamed overflow rejected without Content-Length', streamBlocked, 'MOCK', 'bytes counted while streaming');

  // partial file cleaned up after failure
  const parts = fs.existsSync(path.join(root, 'assets', 'external', 'polyhaven', 'textures'))
    ? fs.readdirSync(path.join(root, 'assets', 'external', 'polyhaven', 'textures')).filter((f) => f.includes('.part.'))
    : [];
  record('limits', 'no .part files left behind after failures', parts.length === 0, 'LOCAL', `found ${parts.length}`);

  // malformed Content-Length must not bypass enforcement
  let malformedCl = false;
  try {
    await PH.downloadFile('https://dl.polyhaven.org/bad.jpg', abs + '.bad.jpg', {
      maxBytes: 1000, root, expectedKind: 'jpeg', overwrite: true,
      fetchImpl: async () => ok200(Buffer.concat([JPEG, bytes(4000, 0x44)]), 'image/jpeg', { 'content-length': 'not-a-number' }),
    });
  } catch (e) { malformedCl = /exceeded max_bytes/i.test(e.message); }
  record('limits', 'malformed Content-Length ignored, stream still enforced', malformedCl, 'MOCK', 'header "not-a-number"');

  // provider hash mismatch discards the file
  let hashBlocked = false;
  try {
    await PH.downloadFile('https://dl.polyhaven.org/h.jpg', abs + '.h.jpg', {
      maxBytes: 1024 * 1024, root, expectedKind: 'jpeg', overwrite: true,
      expectedMd5: 'deadbeefdeadbeefdeadbeefdeadbeef',
      fetchImpl: async () => ok200(JPEG, 'image/jpeg'),
    });
  } catch (e) { hashBlocked = /hash mismatch/i.test(e.message); }
  const hExists = fs.existsSync(abs + '.h.jpg');
  record('content', 'provider hash mismatch discards file', hashBlocked && !hExists, 'MOCK', 'expected MD5 wrong');
}

async function testContainment() {
  console.log('\n=== 4. Filesystem containment [LOCAL] ===');
  const root = SANDBOX;

  for (const [name, mod] of ALL) {
    let traversal = false;
    try { await mod.resolveDestination(root, '../../escape.jpg'); } catch { traversal = true; }
    record('containment', `${name}: ../../ traversal rejected`, traversal, 'LOCAL', '');
  }

  let absolute = false;
  try { await PH.resolveDestination(root, '/etc/passwd'); } catch { absolute = true; }
  record('containment', 'absolute destination rejected', absolute, 'LOCAL', '/etc/passwd');

  let empty = false;
  try { await PH.resolveDestination(root, '   '); } catch { empty = true; }
  record('containment', 'empty destination rejected', empty, 'LOCAL', '');

  // legitimate path resolves inside the provider folder
  const good = await PH.resolveDestination(root, 'textures/a/b.jpg');
  // resolveDestination returns a realpath-normalised path; compare like for like.
  const rootReal = fs.realpathSync(root);
  record('containment', 'valid relative path resolves inside provider folder',
    good.startsWith(path.join(rootReal, 'assets', 'external', 'polyhaven') + path.sep), 'LOCAL', 'textures/a/b.jpg');

  // symlink escape: provider dir -> outside
  const outside = path.join(SANDBOX, 'outside');
  const linkLeaf = path.join(SANDBOX, 'assets', 'external', 'polyhaven', 'linkleaf');
  let symlinkSupported = true;
  try {
    await fsp.mkdir(outside, { recursive: true });
    if (!fs.existsSync(linkLeaf)) fs.symlinkSync(outside, linkLeaf, 'dir');
  } catch (e) {
    symlinkSupported = false;
  }

  if (!symlinkSupported) {
    record('containment', 'symlink escape rejected', false, 'LOCAL',
      'BLOCKED: this filesystem does not permit symlink creation (FUSE)', true);
  } else {
    let symBlocked = false;
    try { await PH.resolveDestination(root, 'linkleaf/hidden.jpg'); } catch (e) { symBlocked = /symlink|outside/i.test(e.message); }
    record('containment', 'symlink escape rejected', symBlocked, 'LOCAL', 'link -> outside dir');
  }

  // overwrite protection
  const dest = 'textures/exists.jpg';
  const abs = await PH.resolveDestination(root, dest);
  await fsp.writeFile(abs, 'existing');
  let noOverwrite = false;
  try {
    await PH.downloadFile('https://dl.polyhaven.org/x.jpg', abs, {
      maxBytes: 1024, root, expectedKind: 'jpeg', fetchImpl: async () => ok200(JPEG, 'image/jpeg'),
    });
  } catch (e) { noOverwrite = /already exists/i.test(e.message); }
  record('containment', 'existing destination refused without overwrite', noOverwrite, 'LOCAL', '');
}

async function testManifestConcurrency() {
  console.log('\n=== 5. Manifest concurrency & integrity [LOCAL] ===');
  const root = SANDBOX;

  // concurrent appends must all survive, with the file staying valid JSON
  const writes = [];
  for (let i = 0; i < 8; i++) {
    writes.push(PH.recordManifest(root, { provider: 'polyhaven', asset_id: 'test_' + i, seq: i }));
  }
  let allOk = false;
  try {
    await Promise.all(writes);
    const parsed = JSON.parse(await fsp.readFile(path.join(root, 'assets', 'external', 'polyhaven', 'manifest.json'), 'utf8'));
    allOk = Array.isArray(parsed) && parsed.length === 8 && parsed.every((e, i) => e.seq === i);
  } catch { /* ignore */ }
  record('manifest', '8 concurrent manifest writes all preserved', allOk, 'LOCAL', 'serialised + atomic rename');

  // corrupt manifest must not be silently overwritten
  const corruptDir = path.join(root, 'assets', 'external', 'ambientcg');
  await fsp.writeFile(path.join(corruptDir, 'manifest.json'), '{ this is not json');
  let corruptBlocked = false;
  try { await AC.recordManifest(root, { provider: 'ambientcg', asset_id: 'x' }); }
  catch (e) { corruptBlocked = /unreadable|refusing/i.test(e.message); }
  const stillCorrupt = (await fsp.readFile(path.join(corruptDir, 'manifest.json'), 'utf8')).includes('this is not json');
  record('manifest', 'corrupt manifest preserved, not overwritten', corruptBlocked && stillCorrupt, 'LOCAL', '');

  // concurrent downloads to the same destination: unique temp files, no leftovers
  const dest = path.join('textures', 'race.jpg');
  const abs = await PH.resolveDestination(root, dest);
  const slow = (tag) => async () => new Response(Buffer.concat([JPEG, Buffer.from(tag)]), { status: 200, headers: { 'content-type': 'image/jpeg' } });
  try {
    await Promise.all([
      PH.downloadFile('https://dl.polyhaven.org/r.jpg', abs, { maxBytes: 1024 * 1024, root, expectedKind: 'jpeg', overwrite: true, fetchImpl: slow('a') }),
      PH.downloadFile('https://dl.polyhaven.org/r.jpg', abs, { maxBytes: 1024 * 1024, root, expectedKind: 'jpeg', overwrite: true, fetchImpl: slow('b') }),
    ]);
  } catch { /* a race loser may fail; leftovers matter more */ }
  const dir = path.dirname(abs);
  const leftovers = fs.existsSync(dir) ? fs.readdirSync(dir).filter((f) => f.includes('.part.')) : [];
  record('manifest', 'concurrent downloads leave no partial files', leftovers.length === 0, 'LOCAL', `leftovers=${leftovers.length}`);
}

async function testProjectRoot() {
  console.log('\n=== 6. Project root discovery [LOCAL] ===');
  let explicitOk = false;
  try { explicitOk = PH.projectRoot(PROJECT) === PROJECT; } catch { /* ignore */ }
  record('root', 'explicit project_root resolves to the real project', explicitOk, 'LOCAL', PROJECT);

  let foundFromSubdir = false;
  try { foundFromSubdir = PH.projectRoot(path.join(PROJECT, 'tooling', 'androidharness-plugins')) === PROJECT; }
  catch { /* ignore */ }
  record('root', 'root found by walking up from a subdirectory', foundFromSubdir, 'LOCAL', 'plugin launch context');

  let sandboxOk = false;
  try { sandboxOk = AC.projectRoot(SANDBOX) === SANDBOX; } catch { /* ignore */ }
  record('root', 'ambientCG finds sandbox root by marker', sandboxOk, 'LOCAL', 'project.godot marker');
}

function testProtocolErrors() {
  console.log('\n=== 7. JSON-RPC error handling [PROC] ===');
  return new Promise((resolve) => {
    const child = spawn(NODE_BIN, [path.join(HERE, 'himesh-polyhaven-assets', 'server.js')], {
      stdio: ['pipe', 'pipe', 'pipe'],
      env: { ...process.env, POLYHAVEN_PROJECT_ROOT: PROJECT },
    });
    let out = '';
    child.stdout.setEncoding('utf8');
    child.stdout.on('data', (d) => { out += d; });
    child.stdin.on('error', () => {});
    child.stderr.resume();

    child.stdin.write('this is not json\n');
    child.stdin.write(JSON.stringify({ jsonrpc: '2.0', id: 2, method: 'does/not/exist', params: {} }) + '\n');
    child.stdin.write(JSON.stringify({ jsonrpc: '2.0', id: 3, method: 'tools/call', params: { name: 'nope_tool', arguments: {} } }) + '\n');
    child.stdin.write(JSON.stringify({ jsonrpc: '2.0', id: 4, method: 'tools/list' }) + '\n');

    setTimeout(() => {
      child.kill();
      const lines = out.trim().split('\n').filter(Boolean).map((l) => { try { return JSON.parse(l); } catch { return null; } });
      const parseErr = lines.find((m) => m && m.error && m.error.code === -32700);
      const methodErr = lines.find((m) => m && m.id === 2 && m.error && m.error.code === -32601);
      const toolErr = lines.find((m) => m && m.id === 3 && m.error && m.error.code === -32602);
      const listOk = lines.find((m) => m && m.id === 4 && m.result && Array.isArray(m.result.tools));

      record('protocol', 'malformed JSON -> -32700', !!parseErr, 'PROC', 'parse error');
      record('protocol', 'unknown method -> -32601', !!methodErr, 'PROC', 'method not found');
      record('protocol', 'unknown tool -> -32602', !!toolErr, 'PROC', 'invalid params');
      record('protocol', 'server stays responsive after errors', !!listOk, 'PROC', 'tools/list answered');
      resolve();
    }, 2500);
  });
}

/* ---------------------------------------------------------------- main */
(async () => {
  console.log('Hardening suite — real guard code, sandbox:', SANDBOX);
  console.log('Node:', NODE_BIN, process.version);
  await setupSandbox();

  await testUrlValidation();
  await testRedirects();
  await testContentValidation();
  await testContainment();
  await testManifestConcurrency();
  await testProjectRoot();
  await testProtocolErrors();

  const pass = results.filter((r) => r.ok && !r.blocked).length;
  const fail = results.filter((r) => !r.ok && !r.blocked).length;
  const blocked = results.filter((r) => r.blocked).length;
  console.log(`\nSUMMARY: ${pass} passed, ${fail} failed, ${blocked} blocked, ${results.length} checks`);
  if (fail) {
    console.log('FAILED:');
    for (const f of results.filter((r) => !r.ok && !r.blocked)) console.log(` - [${f.section}] ${f.name}: ${f.detail}`);
  }
  fs.writeFileSync(path.join(HERE, 'test-results-hardening.json'),
    JSON.stringify({ at: new Date().toISOString(), sandbox: SANDBOX, node: process.version, results }, null, 2));

  try { fs.rmSync(SANDBOX, { recursive: true, force: true }); } catch { /* ignore */ }
  process.exit(fail ? 1 : 0);
})();
