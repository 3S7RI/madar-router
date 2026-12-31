# Authenticity endpoint

Live at https://madar-license.mohamad91xm.workers.dev/check (worker `madar-license`, account 9941925b4778c9b1e6801d08c09b6c7c).

One route, a few constants, no database and no state. The app sends its package
name, its version code and the SHA-256 of its signing certificate on launch.

The answer can only take the app away. The app refuses to start when this says
the copy is not authentic; a "valid" answer unlocks nothing, because the app has
already checked its own certificate on the device (the Kotlin `AppSignature`
check against `BuildConfig.EXPECTED_SIGNATURE`).

## Deploy

```sh
cd worker
npx wrangler deploy --config wrangler.toml
```

The first deploy prints the address, `https://madar-license.<account>.workers.dev`.
The app's copy of that address lives as scrambled bytes in
`lib/core/license_gate.dart`; regenerate them after the first deploy (see the
note in that file) and rebuild the APK.

Check it is up:

```sh
curl -s https://madar-license.<account>.workers.dev/check    # {"ok":true}
curl -s -X POST https://madar-license.<account>.workers.dev/check \
  -H 'content-type: application/json' \
  -d '{"pkg":"com.madar.router.madar_app","vc":1798680771,"sig":"15ecbc0dbb4a5d195e096e3b21368d54ea95ac78990590260d1738b09fe43307"}'
# {"valid":true}
```

## Local test

```sh
node worker/test.mjs
```

Runs the handler against mock requests: our build, a newer build, another
package, an old build, a repack signed with a different key, a missing
signature, and the wrong method.

## What the constants are

- `PACKAGE`: the application id.
- `SIGNATURE`: SHA-256 of the release signing certificate, read from the v2
  signing block of the published APK. Stable because every build is signed with
  the same key.
- `MIN_VERSION`: the first published build. A minimum, not an exact match,
  because the version code is the commit time and changes every build.
