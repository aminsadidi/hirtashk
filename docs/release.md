# Release build (Myket)

The workflow `.github/workflows/release.yml` builds a signed APK. It runs when a tag like
`v0.2.0` is pushed, or by hand from the Actions tab ("Release" → "Run workflow").
The APK is attached to the run as the artifact `hirtashk-release-apk`.

Nothing secret is in the repo. The workflow reads these from GitHub
(Settings → Secrets and variables → Actions):

| Name | Kind | What |
|------|------|------|
| `ANDROID_KEYSTORE_BASE64` | secret | the release keystore file, base64-encoded |
| `ANDROID_KEY_ALIAS` | secret | the key alias inside the keystore |
| `ANDROID_KEY_PASSWORD` | secret | the keystore/key password (use the same one for both) |
| `MYKET_PUBLIC_KEY` | secret | RSA public key from the Myket developer panel (shop works only with it) |
| `SERVER_URL` | variable | online server address, e.g. `wss://play.example.ir` (online play works only with it) |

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

- `version/name` comes from the tag (`v0.2.0` → `0.2.0`).
- `version/code` is `100 + run number`, so it always grows.

## Before uploading to Myket

1. Test the APK on a phone (install, play a match, open the shop, restore purchases).
2. Check the store listing: description, screenshots, privacy policy (`docs/privacy-fa.md`),
   support email and phone (also shown in the game's contact screen).
3. Purchases: the four products from `docs/platform.md` exist in the Myket panel.

## Android permissions (keep this list minimal)

- `INTERNET`: online play and Myket purchases.
- `VIBRATE`: short haptic feedback; the player can turn it off in settings.
- `ir.mservices.market.BILLING`: added by the Myket billing library.

No other permission is used. Any new one needs a reason here and in `docs/privacy-fa.md`.

### AD_ID is stripped in CI

The Myket billing plugin (`addons/`, which we do not edit) pulls in `play-services-ads-identifier`,
and that library merges `com.google.android.gms.permission.AD_ID` into the manifest. We do not use ads,
so both workflows (`ci.yml` APK job and `release.yml`) do this after the Android build template is installed:

1. `tools/strip_ad_id.sh` adds `<uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"/>`
   (and `xmlns:tools` on `<manifest>` if missing) to the manifest under `android/build/`. It is idempotent.
2. After the export, `tools/check_no_ad_id.sh <apk>` runs `aapt2 dump permissions` from the SDK build-tools and fails
   the job if AD_ID is still in the APK.

The template is installed by a throw-away first export (`Install Android build template` step), then the real export runs.
If the check ever fails, look at the merged manifest in the job log before changing anything.
