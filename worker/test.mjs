// Runs the worker's handler against mock requests, the same way the app calls
// it. No network, no deploy: `node test.mjs`.
import worker from './madar-license.js';

const call = (body, method = 'POST') =>
  worker.fetch(
    new Request('https://madar-license.example/check', {
      method,
      headers: { 'content-type': 'application/json' },
      body: method === 'POST' ? JSON.stringify(body) : undefined,
    }),
  );

// The fingerprint of the release certificate, read out of the published APK's
// v2 signing block. Every build is signed with the same key.
const OURS = '15ecbc0dbb4a5d195e096e3b21368d54ea95ac78990590260d1738b09fe43307';

const cases = [
  ['our own build', { pkg: 'com.madar.router.madar_app', vc: 1798680771, sig: OURS }, true, ''],
  ['newer build', { pkg: 'com.madar.router.madar_app', vc: 1798999999, sig: OURS }, true, ''],
  ['another package', { pkg: 'com.example.repack', vc: 1798680771, sig: OURS }, false, 'package'],
  ['older than anything we shipped', { pkg: 'com.madar.router.madar_app', vc: 100, sig: OURS }, false, 'version'],
  ['no version', { pkg: 'com.madar.router.madar_app', sig: OURS }, false, 'version'],
  ['empty body fields', {}, false, 'package'],
  ['a repack signed with another key', { pkg: 'com.madar.router.madar_app', vc: 1798680771, sig: 'cd'.repeat(32) }, false, 'signature'],
  ['no signature at all', { pkg: 'com.madar.router.madar_app', vc: 1798680771 }, false, 'signature'],
  ['the fingerprint with colons', { pkg: 'com.madar.router.madar_app', vc: 1798680771, sig: OURS.toUpperCase().match(/../g).join(':') }, true, ''],
];

let failed = 0;
for (const [name, body, expectValid, expectReason] of cases) {
  const res = await call(body);
  const out = await res.json();
  const ok = out.valid === expectValid && (expectReason === '' || out.reason === expectReason);
  if (!ok) failed++;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}: ${JSON.stringify(out)}`);
}

const get = await worker.fetch(new Request('https://madar-license.example/check'));
console.log(`${get.status === 200 ? 'ok  ' : 'FAIL'} GET smoke test: ${get.status}`);

const bad = await call({ pkg: 'com.madar.router.madar_app', vc: 1798680771 }, 'PUT');
console.log(`${bad.status === 405 ? 'ok  ' : 'FAIL'} wrong method: ${bad.status}`);

console.log(failed === 0 ? 'all worker cases passed' : `${failed} worker case(s) failed`);
process.exit(failed === 0 ? 0 : 1);
