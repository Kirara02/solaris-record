# Releasing

Releases are built by GitHub Actions (`.github/workflows/release.yml`) when you push a version tag. Android, Windows, Linux, macOS and iOS (unsigned) are built; web is not.

## One-time setup: Android signing key

Android updates only install over the same signing key, so create one key, keep it forever and back it up somewhere safe (losing it means users can't update, and it must never be committed).

```bash
keytool -genkeypair -v -keystore solaris-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias solaris
```

Create an environment named **`release`** (GitHub → Settings → Environments → New environment) and add these four secrets to it under *Environment secrets*. The Android job runs in that environment, so the secrets are only available to release builds. (Plain repository secrets with the same names also work.) Optionally add *Required reviewers* to the environment to approve each release before it is signed.

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the keystore, base64 encoded: `base64 -i solaris-release.jks \| pbcopy` (macOS) or `base64 -w0 solaris-release.jks` (Linux) |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password |
| `ANDROID_KEY_ALIAS` | `solaris` (the alias you used) |
| `ANDROID_KEY_PASSWORD` | the key password |

The release workflow refuses to run without them, so a debug-signed APK is never published.

### Signing locally (optional)

Create `android/key.properties` (it is git-ignored):

```properties
storeFile=/absolute/path/to/solaris-release.jks
storePassword=...
keyAlias=solaris
keyPassword=...
```

Without that file, release builds fall back to the debug key, so `flutter run --release` still works for contributors.

## Branches

`main` is production: the app reads `redeem-codes.json` and `announcements.json` from it, and releases are tagged on it. Day-to-day work goes on `dev` and reaches `main` through a pull request, so a push to `dev` never changes what users see. CI runs on both branches and on pull requests.

Daily work:

```bash
git switch dev
# change code, run flutter analyze
git add -A && git commit -m "feat(guide): ..."
git push            # first time: git push -u origin dev
```

After a release, bring `dev` back in line with `main`:

```bash
git switch dev && git merge main && git push
```

Changes that should go live without a release (a new redeem code, an announcement) are the exception: commit them to `main` through a small pull request, then merge `main` back into `dev` as above. Everything else waits for the next release.

## Making a release

1. Add a `## <version>` section to `CHANGELOG.md` listing what is new (the workflow shows it on the release page and refuses to run without it). Then set the new version in `pubspec.yaml`, for example `version: 1.0.1+2`. Only the `1.0.1` part is used; CI sets the build number to the commit count.
2. Merge `dev` into `main` (pull request), and wait for the CI check to pass.
3. Tag and push:

   ```bash
   git tag v1.0.1
   git push origin v1.0.1
   ```

   The workflow fails early if the tag does not match the version in `pubspec.yaml`. A tag with a suffix (`v1.1.0-beta.1`) is published as a pre-release.
4. When the run finishes, the release page has the Android APKs (per ABI), a Windows zip, a Linux tarball, an unsigned iOS IPA, a macOS disk image (`.dmg`, built with `create-dmg`; the zip is published too for older app versions) and `SHA256SUMS.txt`.

## What the app does with a release

Installed apps look at the latest GitHub release and offer it in an update dialog (Android installs it in the app; other platforms open the download). Two things from the release matter to that:

- **File names.** The app picks its file by name: `…-android-arm64-v8a.apk`, `…-android-armeabi-v7a.apk`, `…-android-x86_64.apk`, `…-windows-x64.zip`, `…-macos.dmg` (plus `…-macos.zip`, still published for older app versions) and `…-linux-x64.tar.gz`. Keep that naming if you change the workflow, and update `assetSuffixFor` in `lib/src/features/update/domain/update_info.dart` with it.
- **The description.** The dialog shows the release notes up to the first `---` line, which is where the standard download footer starts, so the `CHANGELOG.md` section is what users read in the app.

Pre-releases and drafts are not offered: only the latest stable release counts.

## Known limits

- **Windows and macOS builds are not code-signed.** Windows shows a SmartScreen warning and macOS asks the user to remove the quarantine flag (`xattr`) or use *Open Anyway* in Privacy & Security; right-click → Open no longer works on macOS 15 and later. Signing needs a paid certificate (a Windows code-signing certificate, or an Apple Developer ID with notarization).
- **iOS** is an unsigned IPA (`…-ios-unsigned.ipa`). It has to be signed by the user with AltStore, Sideloadly or TrollStore (a free Apple ID's signature lasts 7 days). There is no TestFlight or App Store build, which needs an Apple Developer account, and no in-app update check: install each new IPA yourself.
- **Web** is not built: the database needs extra wasm files and the game's API is probably blocked by CORS in browsers.

## Nightly builds

The same workflow builds `dev` every night at 01:00 WIB, and on demand (`gh workflow run release.yml`), and replaces the single `nightly` pre-release. A scheduled run is skipped when `dev` hasn't moved. GitHub only runs schedules and manual starts from the workflow file on `main`.

Stable and nightly install over each other (same app id and signing key). Their build numbers are both the commit count, and each release body ends with `<!-- build: N -->`, which the app reads: it never offers a build numbered below the installed one, so someone on nightly returns to stable with the next stable release. The app finds a nightly's version in the release title (`Nightly 1.11.0 (245)`).

Schema changes reach nightly users first, so keep every `onUpgrade` step working from the last nightly, not only from the last release.
