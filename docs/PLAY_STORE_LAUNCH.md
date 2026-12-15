# Massar — Google Play launch checklist

> Written 2026-11-20 from a full audit of the app and backend. It lists what is **done in the code**, what **only you can do** (accounts, keys, decisions, hosting) and the exact steps. Nothing here has been deployed or uploaded; no store account was touched.

---

## 1. Blockers — the app cannot be published until these are solved

| # | Blocker | Why | What to do |
|---|---|---|---|
| 1 | **No production server** | The app talks to a LAN address (`http://192.168.1.10:8000`). A phone anywhere else cannot reach it, and a released Android app blocks plain `http://`. | Deploy the backend (see §4) and build the app with `--dart-define=API_BASE_URL=https://your-api`. A release build **refuses to start** without an `https://` address (by design: no silent LAN fallback). |
| 2 | **`applicationId` is `com.example.massar`** | Google Play rejects `com.example.*`, and the id can **never** be changed after the first upload. | Choose the final id (e.g. `com.<yourname>.massar`) and tell me / edit `android/app/build.gradle` (`applicationId`; optionally also `namespace` and the Kotlin package). |
| 3 | **No upload key** | Release builds are signed with the debug key; Play refuses those. `flutter build appbundle` now **stops with an error** until `android/key.properties` exists (so a debug-signed bundle can't be uploaded by accident). | Create the key (§3). Keep the `.jks` file and passwords safe: losing them can lock you out of updates. |
| 4 | **OTP delivery cannot run on a hosted server** | The WhatsApp sender is a Node program linked to a phone by QR code and runs next to the backend on *your PC*. A hosted backend (Render etc.) cannot reach it, and a free host sleeps / loses the saved session. It also breaks WhatsApp's rules (the number can be banned). | Pick one: **(a)** official WhatsApp Business **Cloud API** (`OTP_DRIVER=whatsapp`, already coded, needs a Meta business account + approved template + token) — recommended for a public app; **(b)** keep the bridge on an always-on machine/VPS you control (accepting the ban risk). |
| 5 | **Account deletion + privacy policy** | Play requires both for an app with sign-up. | **Done in code** (§2). You still need the live URLs (they exist once the backend is deployed) and a real `SUPPORT_EMAIL`. Have the privacy text reviewed — it is a draft written from what the app actually collects. |
| 6 | **Can you create a Play developer account?** | Registration needs a supported country/payment method and ID verification. Syria is a sanctioned country and **may not be supported** for developer registration or payouts. I could not verify this. | Check Google's current list for your country **before** spending time; some developers register through a trusted person/company in a supported country. This decides whether the Play Store is possible at all (an APK/other store is the fallback). |
| 8 | **Target Android version (API) is too old, and release builds cannot be made on this PC** | Play only accepts releases that target a recent Android API (35 or higher at the time of writing; check the Play Console for the current number). This project builds with Flutter 3.27.4 / Android Gradle Plugin 8.1.0 / Gradle 8.3, which target API 34. Raising it needs a newer Gradle plugin (AGP ≥ 8.6, Gradle ≥ 8.7) and most likely a newer Flutter. I tried AGP 8.6 / 8.10 / 8.5: the downloads stall on this PC's network (the Gradle plugin portal) and were rolled back, so the project is unchanged at API 34. Separately, **a release build needs the Flutter engine's release files from `storage.googleapis.com`, and that connection is reset on this PC** (`Connection reset` for `io.flutter:arm64_v8a_release`). Debug builds only work because their files were already cached. | Try on a working connection (the VPN you have installed may fix it): `flutter upgrade`, then `flutter build appbundle --release --dart-define=API_BASE_URL=https://…`, and fix whatever the newer Flutter reports. Set `targetSdk`/`compileSdk` in `android/app/build.gradle` and the plugin versions in `android/settings.gradle` as the new Flutter's template does. Test the app on an Android 15 phone afterwards (edge-to-edge screens and the notch handling in `MainActivity.kt` change at API 35). |
| 7 | **New personal accounts must test first** | Google requires a closed test with a minimum number of testers for a minimum number of days before production, for personal developer accounts created recently (the numbers change — check the Play Console). | Plan for a closed-testing period (§6). |

---

## 2. Done in this audit (code)

**Security**
- The app **printed passwords, login tokens and one-time codes to the device log** (`di.dart`, `dio_service.dart`). Now: logging happens only in debug builds, secrets are replaced by `***`, uploaded files are only counted (`core/utils/app_logger.dart`, `core/network/api_interceptor.dart`; 17 tests in `network_errors_test.dart`).
- **Any signed-in user (anyone who signs up, even guests) could create, rename or delete provinces through the API.** Now admin-only (`api.admin` middleware, 8 tests).
- **The seeded admin had the public password `admin123`.** Production now refuses to seed an admin without `ADMIN_PASSWORD` (≥ 12 characters, not the old default); the demo user is never created in production.
- **Passwords were silently altered** by the input sanitizer (`pass<word1` became `pass`). Passwords are now exempt.
- The Google Maps key was committed in `AndroidManifest.xml`. It now comes from `android/local.properties` (git-ignored) or the `MAPS_API_KEY` environment variable. **It is still in git history: restrict it in Google Cloud Console (Android apps → package name + SHA-1) or create a new one.**

**Play requirements**
- **Delete account**: `POST /api/auth/delete-account` (password-confirmed; removes the profile, photo, favourites, ratings, pending codes; recalculates place ratings; admins cannot delete themselves this way) and an in-app **Profile → Delete account** screen with a final confirmation (EN/AR). 10 backend + 18 app tests.
- Public pages **`/privacy`** and **`/delete-account`** (English + Arabic) — use these as the *Privacy policy URL* and *Account deletion URL* in the Play Console.
- Google/Facebook buttons on the login screen did nothing; they are **hidden** until real social sign-in exists (`_socialLoginEnabled` in `login_screen.dart`).
- Android: app name "Massar" / "مسار" (resource strings), Maps key placeholder, upload-key signing that stops a debug-signed bundle. **`targetSdk` is still 34** (see blocker 8).

**Errors**
- Network failures showed Dio's technical text ("The request connection took longer than 0:00:30…"). They are now plain sentences — no connection / too slow / server problem / generic — in English and Arabic. The API's own messages ("The code is incorrect.") are unchanged.

**Colors, pages, repeated code**
- New `error` color role in the theme (readable on both light and dark pages); every `Colors.red` on the sign-in screens uses it.
- Cities and Places pages were fixed-white / Arabic-only: now theme-aware and translated. Removed the tiles that showed the internal province id and "Last update: *id*" (a bug).
- One `AppNetworkImage` + `imageUrl()` replaces five copies of the image-loading code (loading and error placeholders now consistent, light and dark).
- One `PrimaryButton` and one `FormErrorText` replace six copies each.
- Deleted dead files (`error_handler.dart`, `failure.dart`), the stale counter test, and fixed the file name with a space (`routes_generator .dart`). `flutter analyze`: no errors or warnings.

---

## 3. Create the upload key (once, on your PC)

```bash
keytool -genkey -v -keystore C:\massar-keys\massar-upload.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `massar/android/key.properties` (git-ignored):

```
storePassword=THE_STORE_PASSWORD
keyPassword=THE_KEY_PASSWORD
keyAlias=upload
storeFile=C:/massar-keys/massar-upload.jks
```

Back the `.jks` file and both passwords up somewhere safe and **outside the project**. In the Play Console keep **Play App Signing** on (default): Google holds the real signing key and this one is only your *upload* key.

## 4. Backend for production (Render + Neon, as in `DEPLOYMENT_GUIDE.md`)

Environment variables to set on the host (never in git):

`APP_ENV=production`, `APP_DEBUG=false`, `APP_URL=https://…`, a **new** `APP_KEY`, the database variables, `SESSION_SECURE_COOKIE=true`, `LOG_CHANNEL=stderr`, `SUPPORT_EMAIL=you@…` (shown on the privacy/delete pages), `ADMIN_PASSWORD=` (then run `php artisan db:seed --class=AdminSeeder` once), `OTP_DRIVER=` (see blocker 4; **no** `OTP_TEST_RECIPIENT`), and S3-compatible storage variables.

**Uploaded files need object storage.** Hosts like Render wipe local files on every restart. This now includes **profile photos** (added 2026-11-20) as well as place/province/offer images (`PRODUCTION_AUDIT.md` §2).

After deploying, check by hand: `https://…/api/offers`, `https://…/privacy`, `https://…/delete-account`, admin login (`/login`), sign-up with a real number, photo upload, delete account.

## 5. Build the release

```bash
cd massar
flutter build appbundle --release --dart-define=API_BASE_URL=https://YOUR-API-ADDRESS
```

Output: `build/app/outputs/bundle/release/app-release.aab`. Raise `version:` in `pubspec.yaml` (`1.0.0+1`: the number after `+` must go up with every upload).

To try a release build on your own phone before the key exists: `flutter build apk --release --dart-define=API_BASE_URL=https://…` (debug-signed, never upload it).

## 6. Play Console

- **Store listing** (Arabic + English): name, short description (80 chars), full description, **icon 512×512** (the app still uses the **default Flutter icon** — replace it, e.g. with `flutter_launcher_icons`), **feature graphic 1024×500**, 2–8 phone screenshots, category (Travel & Local), contact email, privacy policy URL (`/privacy`).
- **App content**: Data safety — collects phone number / email, name, photos (optional profile photo), user content (favourites, ratings); data encrypted in transit; users can request deletion → URL `/delete-account`; no ads; no location. Content rating questionnaire. Target audience: not children.
- **App access**: the app can be browsed as a guest; also give reviewers a test account.
- **Testing**: internal test → closed test (see blocker 7) → production.
- Google Maps key: add the **upload key's SHA-1** *and* the **Play App Signing SHA-1** (Play Console → App integrity) to the key's restrictions, or the map is blank in the store version.

## 7. What was verified (2026-11-20/21)

**Verified**
- Backend: 134 automated tests pass. On your running local server: `/privacy` and `/delete-account` return 200; a normal user gets **403** deleting a province; sign-up → login with the password `pa<ss&word 1` (the sanitizer bug) works; delete-account with a wrong password → 400, none → 422, right → 200; the old token → 401; login after deletion → 401. The test accounts removed themselves / were deleted.
- App: 256 automated tests pass; `flutter analyze` has no errors or warnings (7 style notes). A **debug APK for 64-bit ARM builds** with the new Android configuration (app name resource, Maps key placeholder, signing block, manifest merge).

**Not verified — you need to do these**
- **A release build** (`assembleRelease` / `bundleRelease`): the engine files could not be downloaded here (blocker 8).
- **Installing and running on your phone**: the phone was no longer connected to this PC when I got to it. Run `flutter run -d <your phone>` (debug) to check Delete account, the profile step and the new code screen on the device.
- A click-through of the app in a browser: the debug web page did not start in my browser pane this time (not an app error that I could find; the same screens are covered by widget tests and were rendered to images earlier).
- Real WhatsApp delivery to a second phone, a photo picked from a real gallery/camera, the Play Store itself.

## 8. Not done / for later

- Real **Google / Facebook sign-in** (hidden for now).
- The Places page shows only name and photos (no description, price, rating or favourite button); the **Favourites** tab and **About** row are placeholders; the Home app-bar avatar is still a stock photo.
- **Password reset** ("forgot password") does not exist: someone who forgets a password cannot recover the account. Worth adding before many real users.
- 401 handling: if a token is ever revoked the app keeps showing the signed-in screens until a request fails.
- The input sanitizer HTML-escapes text (a name like `O'Neil` is stored as `O&#039;Neil`); only passwords were exempted.
- Rate limits are per route; no CAPTCHA on sign-up.
