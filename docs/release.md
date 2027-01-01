# Release build (Myket)

The workflow `.github/workflows/release.yml` builds a signed APK. It runs when a tag like
`v0.2.0` is pushed, or by hand from the Actions tab ("Release" → "Run workflow").
The artifact `hirtashk-release-apk` holds three signed files (`tools/export_apks.sh`):

| File | Phones | Version code |
|------|--------|--------------|
| `hirtashk-arm64.apk` | 64-bit (almost all phones today), smallest download | base + 2 |
| `hirtashk-armv7.apk` | old 32-bit phones | base + 1 |
| `hirtashk.apk` | every phone, about 25 MB bigger | base |

If the Myket panel takes several APKs for one version, upload the first two; if it takes only one, upload `hirtashk.apk`.
Never upload only the arm64 file: 32-bit phones could not install it. (Whether the panel takes several was not confirmed.)

Nothing secret is in the repo. The workflow reads these from GitHub
(Settings → Secrets and variables → Actions):

| Name | Kind | What |
|------|------|------|
| `ANDROID_KEYSTORE_BASE64` | secret | the release keystore file, base64-encoded |
| `ANDROID_KEY_ALIAS` | secret | the key alias inside the keystore |
| `ANDROID_KEY_PASSWORD` | secret | the keystore/key password (use the same one for both) |
| `MYKET_PUBLIC_KEY` | in `release.yml` | RSA public key from the Myket developer panel (shop works only with it; not a secret, it ships in the APK) |
| `SERVER_URL` | variable (optional) | online server address; without it the build uses `wss://play.botikamin.ir`, like the test APK |

## Make the keystore once

On your own computer (Java's `keytool`, comes with Android Studio or any JDK):

```bash
keytool -genkeypair -v -keystore hirtashk-release.keystore -alias hirtashk -keyalg RSA -keysize 2048 -validity 10000
```

```bash
base64 -w0 hirtashk-release.keystore > keystore.b64
```

Put the content of `keystore.b64` in `ANDROID_KEYSTORE_BASE64`, `hirtashk` in
`ANDROID_KEY_ALIAS`, and the password in `ANDROID_KEY_PASSWORD`.

**Keep the keystore file and password safe, in two places.** Every update on Myket must be
signed with the same key; if it is lost, the app cannot be updated.

## Versions

- `version/name` comes from the tag (`v0.2.0` → `0.2.0`); the same goes into `application/config/version`
  (shown in anonymous error reports).
- Run by hand on `main`, the last number is the run number: `1.0.0` → `1.0.17`. With `1.0.0` in the "version" box it gets exactly that
  name and still a higher code: this is how the same version is built again after `MYKET_PUBLIC_KEY` is added. Builds for testers are made this way, so every
  build is signed with the same key, installs over the last one and has its own number in error reports. The test APK of a
  pull request has a throwaway key and cannot be updated: do not give it to players.
- `version/code` is `(100 + run number) * 10` plus 0-2 for the CPU type, so it always grows.
- `tools/prepare_release.sh` writes these and the two values above (Myket key, server URL) into the CI checkout only.
  It is POSIX `sh` + `awk`, because the `godot-ci` image has no Python.

A step-by-step beta guide in Persian (keystore, secrets, server, tag, Myket panel, store text, phone test) is in
`docs/beta-fa.md`.

## Before uploading to Myket

1. Test the APK on a phone (install, play a match, open the shop, restore purchases).
2. Fill `src/game/support_info.gd` (`EMAIL`, `PHONE`): Myket requires both in the game, not only on the store page.
3. Check the store listing: description, screenshots, privacy policy (`docs/privacy-fa.md`),
   support email and phone (also shown in the game's contact screen).
4. Purchases: the four products from `docs/platform.md` exist in the Myket panel. For server-side verification (`verify_purchase`),
   the private game server must be configured with the Myket access token; without it (or offline) the game still grants purchases
   (`unknown` result), it just skips the extra check. A purchase the server proves invalid is rejected and not consumed.

## Android permissions (keep this list minimal)

- `INTERNET`: online play and Myket purchases.
- `VIBRATE`: short haptic feedback; the player can turn it off in settings.
- `ir.mservices.market.BILLING`: added by the Myket billing library.

No other permission is used. Any new one needs a reason here and in `docs/privacy-fa.md`.

### No advertising ID (AD_ID)

The Myket billing plugin (`addons/`, which we do not edit) pulls in `play-services-ads-identifier`, and that library
merges `com.google.android.gms.permission.AD_ID` into the manifest. We show no ads and the privacy policy says so.
Our own editor plugin `tools/android_privacy/` (enabled in `project.godot`) adds
`<uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove" />` to the manifest at
export, so Gradle drops it. Both workflows then run `tools/check_no_ad_id.sh <apk>` (`aapt2 dump permissions`) and
fail if AD_ID is still in the APK.

## Art the game downloads later

343 paintings (upgraded cards, most tales, story chapters 3-6, occasion posters; 38 MB) are not in the APK. The list with sizes and
hashes is `assets/art_packs.json`; `src/game/art/` downloads the parts after the player agrees and falls back to simpler art until then.
The release workflow leaves them out (`tools/art_packs/leave_out.sh`) and stops if a part is not on the server.
When one of these paintings changes, a test fails: commit the painting, run `sh tools/art_packs/build.sh OUT`, copy `OUT/art_packs.json`
to `assets/`, add `OUT/*.pck` to `public/art/` of the server repo (keep the old files for older versions), publish the server, then release.
