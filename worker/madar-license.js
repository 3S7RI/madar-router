/**
 * Madar: one endpoint that answers whether a copy of the app is the one we
 * shipped. No database, no KV, no state, nothing to maintain: the expected
 * values are constants in this file.
 *
 * The answer is only ever used to deny. The app refuses to start when this
 * says the copy is not authentic. A "valid" answer unlocks nothing, because
 * the app has already checked its own signing certificate on the device.
 */

// The app's package name.
const PACKAGE = 'com.madar.router.madar_app';

// SHA-256 of the release signing certificate, lowercase hex, no colons.
// Every build is signed with the same key, so this does not change between
// releases. Empty means "not configured yet" and the check is skipped.
const SIGNATURE =
  '15ecbc0dbb4a5d195e096e3b21368d54ea95ac78990590260d1738b09fe43307';

// The first published build. Every later build passes; a copy older than this
// is not one of ours. This is a minimum, not an exact match, because the
// version code is the commit time and changes with every build.
const MIN_VERSION = 1798680771;

const json = (body, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'cache-control': 'no-store',
    },
  });

export default {
  async fetch(request) {
    // A plain GET is the smoke test after a deploy: it proves the route is up
    // without needing an app.
    if (request.method === 'GET') return json({ ok: true });

    if (request.method !== 'POST') return json({ valid: false, reason: 'method' }, 405);

    let body;
    try {
      body = await request.json();
    } catch {
      return json({ valid: false, reason: 'body' }, 400);
    }

    const pkg = String(body?.pkg ?? '').trim();
    const sig = String(body?.sig ?? '').trim().toLowerCase().replace(/:/g, '');
    const vc = Number(body?.vc ?? 0);

    if (pkg !== PACKAGE) return json({ valid: false, reason: 'package' });
    if (!Number.isFinite(vc) || vc < MIN_VERSION) {
      return json({ valid: false, reason: 'version' });
    }
    if (SIGNATURE !== '' && sig !== SIGNATURE.toLowerCase()) {
      return json({ valid: false, reason: 'signature' });
    }
    return json({ valid: true });
  },
};
