# Massar — Changelog

> Chronological record of implemented changes, ordered newest first. Each entry references the [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) milestone it belongs to. Documentation-only updates (analysis, planning) are noted separately from actual code changes.

---

## 2026-11-20 (launch audit) — security fixes, account deletion, error messages, theme clean-up, Android release setup

**Type**: Audit + fixes (Laravel + Flutter + Android). Backups of modified files went to the session scratchpad. Nothing committed/pushed/deployed. The full launch checklist, blockers and what is left is in [PLAY_STORE_LAUNCH.md](PLAY_STORE_LAUNCH.md).

### Security (found by the audit, all fixed with tests)
- **Logs**: the app printed request bodies (passwords), login tokens and OTP codes via `print` — also in release builds. New `core/utils/app_logger.dart` (`appLog`, `redact`) and `core/network/api_interceptor.dart` (replaces the inline interceptor in `di.dart`): debug builds only, secrets shown as `***`, photo uploads only counted. `MyBlocObserver` is installed in debug only.
- **API authorization**: `POST/PUT/DELETE /api/provinces` only needed *a* login, so any user could change or delete provinces. New `EnsureApiAdmin` middleware (`api.admin`) → 403 for everyone but admins. `tests/Feature/ProvinceApiAuthorizationTest.php` (6).
- **Seeded admin**: `AdminSeeder` created `admin@syria-tourism.com` / `admin123`. Production now throws unless `ADMIN_PASSWORD` is set (≥ 12 chars, not the old default); email from `ADMIN_EMAIL`; `config('app.admin_seed')`; the demo user is skipped in production. `SeedersTest` (5).
- **Passwords altered by `SanitizeInput`** (`strip_tags`/`htmlspecialchars`: `pass<word1` → `pass`). Password fields are now exempt; other text is still cleaned. `PasswordCharactersTest` (7).
- **Maps key** moved out of `AndroidManifest.xml` into `android/local.properties` / `MAPS_API_KEY` (it remains in git history → restrict or rotate it in Google Cloud).

### Google Play requirements
- **Delete account**: `POST /api/auth/delete-account {password}` (guests/social accounts need no password; admins refused; deletes tokens, photo file, pending codes, favourites and ratings, then recalculates the affected places' ratings). `AccountDeletionTest` (10). App: `DeleteAccountScreen`/`DeleteAccountBloc` (password + a final "for good?" dialog, red button, EN/AR), a red **Delete account** row on the Profile tab (`delete_account_test.dart`, 18).
- **Public pages** `/privacy` and `/delete-account` (`LegalController`, `resources/views/legal/*`, English + Arabic; contact from `SUPPORT_EMAIL`). The privacy text is a **draft** describing what the app really collects — it needs the owner's review. `LegalPagesTest` (5).
- Hid the non-functional Google/Facebook buttons (`_socialLoginEnabled = false`).

### Errors
- `DioService.haveErrorLogic` no longer shows Dio's technical text or Arabic-only fallbacks: friendly EN/AR sentences for timeout / no connection / server error / generic (`NetworkMessages`, dictionary entries in `AppStrings`); the API's own `{status:false,message}` answers pass through. `network_errors_test.dart` (17).
- **API address**: `getBaseUrl()` reads `--dart-define=API_BASE_URL`; debug builds fall back to the LAN address; **a release build without an `https://` address throws at start-up** instead of silently using the LAN IP.

### Colors, pages, repeated code
- New `AppColors.error` (both palettes); `AppNetworkImage` + `imageUrl()` replace five image-loading copies; `PrimaryButton` and `FormErrorText` replace six copies each (screens: login, sign-up, code, profile step, edit profile, change password, delete account).
- Cities page: theme-aware, translated, no more internal id tile and no more "Last update: *id*" (now the real date from `updated_at`); Places page themed; place types translated. Both pages still use the old hard-coded white arrow → fixed (was invisible in light mode).
- Removed dead `error_handler.dart` / `failure.dart`, the unusable counter template test, the `bloc` import lint, deprecated `withOpacity`, and renamed `routes_generator .dart` → `routes_generator.dart`.

### Android
- `app/build.gradle`: Maps key placeholder (appended to the placeholders Flutter already sets), upload-key signing from `key.properties`, **`bundleRelease` stops with an error when the key is missing** (debug-signed bundles are refused by Play), app name resource "Massar"/"مسار". `compileSdk`/`targetSdk` stay at Flutter 3.27 defaults (**34**): AGP 8.6 / 8.10 / 8.5 + Gradle 8.7 / 8.11 were tried and rolled back (their downloads stall on this PC), see PLAY_STORE_LAUNCH.md blocker 8. A debug APK (arm64) builds; **a release build could not be made here** (engine release files are blocked, `Connection reset` from storage.googleapis.com).
- **Not changed (needs the owner)**: `applicationId` is still `com.example.massar` (Play refuses it), the launcher icon is still the default Flutter icon, no upload key exists, no production server exists.

---

## 2026-11-20 — Sign-up: confirm password, "Complete your profile" (name + photo), redesigned code screen

**Type**: Feature (Laravel + Flutter). Backups of modified pre-existing files were taken to the session scratchpad. Nothing committed/pushed/deployed.

### Backend
- `PUT /api/auth/profile` also accepts an **`image`** (jpeg/png/jpg/gif/webp, max 2 MB) — extended the existing endpoint, no new route. Multipart needs POST in PHP, so the app posts with `_method=PUT`. Stored in `storage/app/public/profiles/`; the old uploaded photo is deleted; a Google/Facebook avatar URL is never deleted as a file.
- `UserResource`: `profile_image` returns uploaded photos as relative `/storage/...` and leaves full URLs (Google/Facebook avatars) unchanged (it used to prefix `/storage/` to those too, producing a broken path).
- 8 new tests in `ProfileTest` (upload with/without name, replace + delete old file, name-only keeps the image, social URL, non-image 422, >2 MB 422 changes nothing, guest 401). Backend suite: **102 passing**.

### Flutter
- **Confirm password** on sign-up: new field, exact comparison, message "The passwords do not match" (EN/AR); empty/short-password messages still come first. Client-side only.
- **Complete your profile** screen (`presentation/profile_setup_screen/`): photo (gallery; camera on Android/iOS) + required name, shown after the code is confirmed (when the account still has the `user_…` stand-in name) and after email sign-up. The back arrow skips it. Reuses `EditProfileBloc` (now holds a picked photo) and a new `PhotoPicker` interface (`core/media/photo_picker.dart`, `image_picker ^1.2.0`); `AuthService.updateNameAndPhoto` sends multipart. iOS `Info.plist`: photo-library and camera usage descriptions added (the package needs them).
- **Code screen redesign**: header icon, number in a pill, six code boxes (digits stay left-to-right in Arabic; active box highlighted; red on a refused code; editing clears the message), auto-submit when the sixth digit is typed (the Verify button stays; a second submit while one is running is ignored), timer chip, and "Resend code in 0:42" instead of a dead link. Works in light/dark and Arabic.
- **Profile tab** shows the user's photo (initial if none or it fails to load) and now **reloads the saved user when the app becomes signed in** — it stayed stale under the login screens before, so a new name/photo would not have shown.
- Tests: new `profile_setup_screens_test.dart` (32: the profile step, photo chooser, 4 layouts × 2 screens on a 320x568 phone, code-screen design, hand-off after the code, Profile-tab photo), plus bloc/service/screen additions. Mutation-checked (confirm check, profile step after the code, profile reload — the last one first passed for the wrong reason, a race in the test, and was fixed). Flutter: **221 passing + 1 pre-existing failure** (`test/widget_test.dart`, the untouched counter template). `flutter analyze`: no errors/warnings.
- **Verified against the real backend** (temporary test, removed afterwards): registered an email account, uploaded a PNG with the app's own `AuthService`/Dio settings, fetched it back from `/storage/profiles/...` (identical bytes), and a non-image got 422 "The image field must be an image."; the test account and file were deleted.
- Screens were also rendered to images with the real font (temporary, removed): English/Arabic × light/dark look right. Not done: clicking through the real phone sign-up in a browser (it would send a real WhatsApp message from the linked number) and picking a photo on a real device/emulator (the OS photo chooser).

### Known / not done
- No photo change on the Edit Profile screen yet (the pieces exist: `EditProfileBloc` already supports it).
- The Home app-bar avatar is still the stock `i.pravatar.cc` photo.
- The confirm-password rule is client-side only; the API does not require `password_confirmation`.
- Local `.env`: `OTP_TEST_RECIPIENT` removed (it forced every code to 0981174823); codes now go to the number that signs up. The bridge is linked to 0962791525, so a number that is not on WhatsApp gets a "could not send the code" error.

---

## 2026-11-11 — WhatsApp OTP delivery: local Node bridge (QR-linked), 5-minute codes

**Type**: Feature (new Node service + Laravel + Flutter). Backups of modified pre-existing files were taken to the session scratchpad. Nothing committed/pushed/deployed.

### New: `massar_whatsapp_bridge/` (Node 22, no web framework)
- `@whiskeysockets/baileys` **7.0.0-rc14** (release candidate; v6.7.24 is the stable "legacy" line), `pino`, `qrcode-terminal`, all pinned exactly. Linked to the sender number once by scanning a QR code in the terminal; the session is saved in `auth_state/` (git-ignored: it is as sensitive as a password).
- `POST /send-otp` `{phone, otp, ttl_seconds?}` with header `X-Api-Key` (constant-time compare); `GET /health`. Listens on 127.0.0.1:3001. Validates the number (international digits) and 4-8 digit code, checks the number is on WhatsApp, sends a bilingual (Arabic + English) message. Never logs the code; phone numbers are masked in logs. `SENDER_NUMBER` disables sending if a different account is scanned. Auto-reconnect with back-off; a logged-out session stops with instructions.
- 20 `node:test` tests (message wording, validation, auth, 401/400/404/413/502/503 paths, "code never in the log"), using a fake WhatsApp connection. Found and fixed a real bug through them (413 reply was cut off by closing the socket too early).
- `README.md` with the run steps.

### Laravel
- New `WhatsAppBridgeOtpSender` (`OTP_DRIVER=whatsapp_bridge`; `WHATSAPP_BRIDGE_URL`, `WHATSAPP_BRIDGE_KEY`). Delivery failures become `OtpDeliveryException`; the key and code are never logged. 5 new unit tests.
- **Code lifetime 60 s → 5 minutes** (`OTP_TTL_SECONDS` default 300) as requested; `PhoneAuthTest` updated. Backend suite: **94 passing**.
- The existing endpoints already did what the request describes (`/api/auth/phone/register|verify|resend|login`, 6-digit code, Sanctum token) and were kept: they are **not** passwordless — sign-up still takes a password (and email sign-up still exists for people outside Syria). Aliases named `/send-otp` and `/verify-otp` were not added.
- Local `.env`: `OTP_DRIVER=whatsapp_bridge`, bridge URL/key (random, generated; same value in `massar_whatsapp_bridge/.env`). `OTP_TEST_RECIPIENT=963981174823` is still set, so locally every code goes to that number whatever number is typed — remove that line to test with real numbers.

### Flutter
- "Resend code" now unlocks **60 s after a code is sent** (new `OtpState.resendAvailableAt`) instead of only when the code expires, so a 5-minute code does not mean a 5-minute wait. 2 new tests (screen + bloc), mutation-checked.
- Test helper fix: `ProvinceData` (home_page_model.dart) gained a required `places` field in the owner's cities/places work, which stopped `test/search_bloc_test.dart` and `test/search_page_test.dart` from compiling; `test/helpers/search_fakes.dart` now passes `places: const []`. Flutter suite: **169 passing + 1 pre-existing failure** (`test/widget_test.dart`, the untouched counter template).

### Not verified
- **A real message reaching a phone.** Verified: Baileys reaches WhatsApp and prints the QR code; the real Laravel sender talks correctly to the real bridge server (with a fake WhatsApp connection). Linking needs the owner's phone.
- WhatsApp's terms forbid automated messages from unofficial clients: the number can be banned (and new-chat volume is rate-limited by WhatsApp). The official Cloud API driver (`OTP_DRIVER=whatsapp`) remains the safe option for production.

---

## 2026-11-07 — Fix: admin place images (500 error), laptop-sized windows, offer-card overflow

**Type**: Bug fixes (Laravel admin + Flutter). Backups of the modified pre-existing files were taken to the session scratchpad. Nothing committed/pushed/deployed.

### Backend — adding images to a place gave a 500
- **Cause**: `Place::images` is cast to an array (and always read as one), but `Admin/PlaceController` still ran `json_decode()` on it in `update()` (the reported 500: `json_decode(): Argument #1 must be of type string, array given`), `destroy()` and `edit()`, and ran `json_encode()` before saving, which the cast encoded a second time — so photos added through the admin form were stored unreadable and showed as "no images". Creating a place **without** photos also failed (500: the `images` column has no default).
- **Fix**: `PlaceController` passes plain arrays (new private `storeImages()`; `[]` when no photos), deletes the old files from `$place->images` directly, and on update saves the new files before deleting the old ones. `Place::getImagesAttribute` also understands the old double-encoded format, so the 3 places already saved that way show their photos again — no data was modified.
- **Tests**: new `tests/Feature/AdminPlaceImagesTest.php` (12 tests: create with/without photos, edit page, add photos to a place that had none, replace photos and delete old files, keep photos when none uploaded, reject non-image files, delete place and its files, list thumbnail, legacy double-encoded value). Written first and seen failing for the three bugs above. Backend suite: **89 passing**.

### Flutter — wrong size on a laptop
- `.h` scales everything by window width / 375, so a ~1400px-wide window drew everything ~3.7x too big and overflowed. `SizeUtils` now caps the scaling width at `MAX_APP_WIDTH` (480) and the new `lib/app/widget/app_frame.dart` (`AppFrame`, used in `main.dart`'s `MaterialApp.builder`) draws the app in a centred 480-wide column on wider windows (phones are untouched; `MediaQuery` inside reports the column size so dialogs/sheets fit it).
- Home offer cards were 250.h tall but need up to ~256.h for a two-line description ("bottom overflowed" stripes); now 280.h.
- **Tests**: new `test/app_frame_test.dart` (6 tests, mutation-checked). Verified live on a 1400x800 window (Home, Search, Profile, Login, Sign up). Flutter: 167 passing + 1 pre-existing failure (`test/widget_test.dart`, the untouched counter template).
- Known (web only): on `flutter run -d web-server`, images from `/storage/...` and `i.pravatar.cc` are blocked by the browser's CORS policy; the phone and Windows builds are not affected.

---

## 2026-10-31 — Settings: language (English/Arabic), light/dark mode, edit name, change password

**Type**: Feature (Flutter) + backend tests. Backups of every modified pre-existing file were taken to the session scratchpad before editing. Nothing committed/pushed/deployed.

### Backend (`massar_backend/`)
- **No code change** — `PUT /api/auth/profile` and `POST /api/auth/change-password` already existed. New `tests/Feature/ProfileTest.php` (13 tests: name change, email untouched, phone-only account, taken name → 422 field error, own name allowed, empty name, guest 401; password change, wrong current → 400, mismatch/short → 422, phone account, guest 401). Backend suite: **77 passing** (against the throwaway `massar_test` DB).
- Doc fix: `PROJECT_SPECIFICATION.md` listed the change-password fields as `current_password/password`; the real ones are `old_password/new_password/new_password_confirmation`.

### Flutter (`massar/`)
- **New core**: `core/settings/` (`SettingsBloc`/event/state, saved in `SecureStorage`: `app_language`, `app_theme_mode`), `core/l10n/app_strings.dart` (English/Arabic, `context.s`, `message()` for known server texts), `core/resource/app_colors.dart` (`AppColors` theme extension, `context.appColors`).
- **New screens/blocs**: `edit_profile_screen/` (name), `change_password_screen/`, `pages/profile_page/bloc/` (`ProfileBloc` reads the saved user), `widget/language_sheet.dart`, `widget/app_loader.dart` (loading GIF, inverted on the light theme).
- **Modified**: `main.dart` (settings bloc, `theme`/`darkTheme`/`themeMode`/`locale`/localization delegates, status-bar style), `pubspec.yaml` (+`flutter_localizations`), `theme_manager.dart` (`getApplicationTheme(brightness:)`, switch/snackbar/progress themes), `di.dart`, `AuthService`/`AuthRepository` (`updateName`, `changePassword`), `ApiException.displayMessage` (first field error of a 422), `SecureStorage` (+language/theme), and every screen/widget that hard-coded colours or English text: Home, Search, Favorites, Profile, Login, Sign-up, Code screen, error screen, bottom nav, `CustomTextInput` (now follows the language direction instead of always RTL), `CustomButton`, `LoginBtn`, `AuthScaffold`.
- **Behaviour**: dark + English by default; **dark mode is the previous look unchanged**. Choosing Arabic flips the whole UI to RTL. Choices persist across restart and logout and apply before the first frame. Guests can change language and mode from the Profile tab.
- **Bugs found while testing and fixed**: (1) the long Arabic login title overflowed the fixed-height header → title now scales to one line; (2) the Search dropdowns showed empty boxes in Arabic (a bare `TextStyle` dropped the app font) → built from the theme's text style; (3) the loading animation was invisible on the light theme → inverted there; (4) the Login button disappeared into the page in dark mode → kept black; (5) the Profile header used a stock photo from `i.pravatar.cc` for every user → replaced by an initial-letter avatar (also removes a network dependency from tests).

### Testing
- **Flutter**: `flutter analyze` — 0 errors, 0 warnings. `flutter test` — **161 passing**; 1 failing = the untouched default `test/widget_test.dart` counter template (pre-existing). New: `settings_bloc_test`, `app_strings_test` (every word differs in Arabic; known server messages translated; reads the backend controller so an untranslated new message fails), `profile_blocs_test`, `settings_screens_test` (Profile tab signed-in/guest, mode switch, language sheet → Arabic + RTL, edit name, change password, layout of all auth/settings screens in en/ar × light/dark, WCAG-contrast checks of both palettes), `auth_service_test` additions. Mutation check: removing the title scaling makes the Arabic-title test fail.
- **Live** (Flutter web → real backend, built-in browser, 360px): guest Profile → switch light; language sheet → Arabic (RTL, mirrored nav bar); login in Arabic; Profile shows the real name; **edit name** ("Moaz QA" saved, header updated, confirmation shown, backend returned the new name); **change password** — wrong current → Arabic "كلمة المرور الحالية غير صحيحة", correct → changed (backend: new password logs in 200, old 401); Search/Home in light and dark Arabic; settings survived a full server restart. Throwaway test account deleted afterwards.
- **Not tested**: physical device/emulator; screen-reader/accessibility beyond the contrast checks; the Home app-bar avatar (unchanged, still a stock photo that fails to load on web).

### Remaining / flagged
- The API answers in English; Arabic comes from the client-side dictionary. A message added to the backend without a dictionary entry shows in English (the backend-scan test catches `PhoneAuthController`; other controllers aren't scanned).
- Offer/place/city names are shown as stored (not translated).
- "About" row is still a placeholder; email/phone editing and profile pictures are not built.
- Dark mode keeps two low-contrast greys from the original design (placeholder hints on white fields; grey captions on the light sheet, ~2.6:1) — left as they were.

---

## 2026-10-31 — Phone number + email authentication with WhatsApp OTP

**Type**: Feature. **Email auth was kept** (users outside Syria sign in/up with email); phone is added alongside it. Backups of every modified pre-existing file were taken to the session scratchpad before editing. Nothing committed/pushed/deployed.

### Backend (`massar_backend/`)
- **Migrations** (applied to the **dev** DB only): `2026_10_31_190000_add_phone_to_users_table` (`users.email` → nullable; `phone` string(20) nullable unique; `phone_verified_at`), `2026_10_31_190100_create_phone_otps_table` (`phone`, `code_hash`, `attempts`, `expires_at`, `consumed_at`, index `phone,created_at`).
- **New**: `config/otp.php`; `app/Support/PhoneNumber.php` (normalizes `0981174823` → `963981174823`; Syrian mobiles must match `^9639\d{8}$`); `app/Models/PhoneOtp.php`; `app/Services/Otp/` (`OtpSender` interface, `LogOtpSender`, `WhatsAppCloudOtpSender`, `OtpService`, `VerifyResult`, `OtpThrottledException`, `OtpDeliveryException`); `app/Http/Controllers/Api/PhoneAuthController.php`.
- **Modified**: `User` model (+`phone`, `phone_verified_at` cast), `UserResource` (+`phone`), `AppServiceProvider` (binds `OtpSender` from `OTP_DRIVER`), `routes/api.php`, `.env.example` (OTP variables documented), `AuthController::register` (email sign-up: `name` now optional — a unique one is derived from the email — and `password_confirmation` optional, so the sign-up screen needs only identifier + password; the existing client contract still works).
- **Endpoints** (public, `api.rate_limit`): `POST /api/auth/phone/register` (201 → `{phone, expires_in}`), `/verify` (→ `{user, token, token_type}`), `/resend`, `/login` (404 "No account found with this number", 401 "Invalid credentials", 403 "Please confirm your phone number first." with `data.requires_verification`).
- **OTP rules**: 6 digits, random; stored only as `HMAC-SHA256(phone|code, APP_KEY)`; valid **60 s**; max 5 wrong attempts per code; max 5 codes/hour/number; single use; a new code invalidates the old one. `OTP_TEST_RECIPIENT` redirects every code to one number (local `.env` = `963981174823`). `LogOtpSender` writes `[OTP] code …` to `laravel.log` and refuses to run in production.
- **Database changes**: yes (above); existing users untouched.

### Flutter (`massar/`)
- **Modified**: `DioService` (new `ApiException` carrying status code + response body; message unchanged for existing callers), `AuthUser` (email/phone nullable), `AuthService`/`AuthRepository` (`login(identifier, password)` picks the email or phone endpoint, `registerWithEmail`, `registerWithPhone`, `verifyOtp`, `resendOtp`), `SecureStorage` (+`saveSession`), `di.dart`, `LoginBloc`/`LoginScreen` (identifier field "Phone number or email"; "Sign up" link; an unconfirmed number opens the code screen and requests a fresh code).
- **New**: `SignUpScreen` + `SignUpBloc`; `OtpScreen` + `OtpBloc` (injectable clock; 1:00 countdown; Resend only after expiry; digits-only 6-char field); `lib/app/widget/auth_scaffold.dart`; `core/auth/otp_challenge.dart`. After a successful code the three auth screens close together and the user is back where they were, logged in.

### Testing
- **Laravel**: 64 tests passing (phone normalization, OTP expiry/attempts/throttle/single-use/replace, all four endpoints, email register/login regression, sender payloads). Run against a throwaway MySQL DB `massar_test` through a new `DatabaseTestCase` guard that refuses to wipe any DB not named `massar_test*`. Mutation check (TTL changed) correctly fails tests.
- **Flutter**: `flutter analyze` — 0 errors / 0 warnings (infos pre-existing). `flutter test` — 92 passing; 1 failing = the untouched default `test/widget_test.dart` counter template (pre-existing). New: `auth_service_test`, `sign_up_bloc_test`, `otp_bloc_test`, `auth_screens_test` (login/sign-up/code screens and the whole chain); `login_bloc_test` rewritten.
- **Live** (Flutter web app → real backend, built-in browser, 360px wide): unknown number → "No account found with this number"; sign-up with a made-up number → code screen "+963 999 999 901" with live countdown; wrong code → "The code is incorrect." (countdown keeps running); code read from `laravel.log` → logged in and back on Home. Test user/OTP rows deleted afterwards.
- **Not tested**: **actual WhatsApp delivery** (no provider credentials; `WhatsAppCloudOtpSender` verified only with a faked HTTP client); the 60-second expiry in the live app (covered by the fake-clock widget/bloc tests); email sign-up in the live UI (covered by backend + widget tests); a physical device/emulator.

### Remaining / flagged
- Choose the WhatsApp provider and supply credentials (Meta Cloud API: token, phone-number id, approved authentication template), then set `OTP_DRIVER=whatsapp` in production.
- The "phone number is registered?" answers are an intentional account-existence disclosure (product requirement); rate limits are the mitigation.
- On Flutter web, offer images from `192.168.1.9:8000/storage` are blocked by CORS (web-only; unrelated to this change).

---

## 2026-10-31 — Search feature (Flutter + backend fixes) and login moved to the bloc architecture

**Type**: Feature + bug fixes. Backups of every modified pre-existing file were taken to the session scratchpad before editing.

### Backend (`massar_backend/`)
- **`app/Http/Controllers/Api/SearchController.php`** — **bug fix**: `index()` used `$request->query` (Laravel's query-string `InputBag`) as the search term, so **every keyword search returned HTTP 500** ("Object of class InputBag could not be converted to string", confirmed in `storage/logs/laravel.log`). Now `$request->input('query')`. The same defect remains in the *unrouted* `searchProvinces()` / `searchOffers()` — deliberately not touched.
- **`routes/api.php`** — `GET /api/search` moved out of the `auth:sanctum` group into the public group (Guest Mode: Smart Search must not require login). Rate limit unchanged (60/min).
- **APIs affected**: `GET /api/search` (auth requirement removed; response shape unchanged). Verified live: guest → 200; keyword, no-match (`status:true`, empty list), type/province/sort filters; invalid `type` → 422 `Validation failed`; `POST /api/ratings` without a token → still 401; `GET /api/auth/profile` and `/api/favorites` as a guest → still 401.
- **Database changes**: none.

### Flutter (`massar/`)
- **New** `lib/app/presentation/pages/search_page/` in the Home-page architecture: `bloc/` (`search_event`, `search_state` with `NetworkStatus`, `search_bloc`), `core/` (`search_service`, `search_repo`), `model/search_model.dart` (`SearchFilters`, `SearchPagination`, `SearchResult` — reuses the existing `Place`/`ProvinceData`), `widget/search_widget.dart`, `view/search_page.dart` (replaces the placeholder). Registered in `core/di.dart`.
- Behavior: keyword + type chips + city dropdown + sort, pagination ("load more" with de-duplication), stale-response protection, loader / `ErrorScreen` / "No results found" (empty result = `success`, deliberately unlike `HomePageBloc`). Guests see "Sign in to view price" (tap → login → the same screen updates with the real price range).
- **Modified** `lib/app/widget/custom_text_input.dart` — added optional `onSubmitted` / `textInputAction` (backward compatible; no existing caller changed).
- **Login converted to the bloc pattern**: **new** `presentation/login_screen/bloc/{login_event,login_state,login_bloc}.dart`; `view/login_screen.dart` is now `LoginScreen` (BlocProvider) → `LoginView`. UI and behavior unchanged. `LoginBloc` registered in `di.dart`.
- **Bugs found by the tests and fixed before shipping**: the search button was an `ElevatedButton` whose 24px default padding left 5.8px for its icon (real overflow, not a test artifact) → replaced by a small private icon button; the type chips could overflow on narrow screens → `Wrap`; hint "Search places..." rendered as "...Search places" in the RTL field → trailing dots removed; "1 results" → "1 result".

### Testing
- **Flutter**: `flutter analyze` — 0 errors, 0 warnings (31 pre-existing style infos). `flutter test` — **41 passing**; 1 failing = the untouched default `test/widget_test.dart` counter template (pre-existing, unrelated). New: `search_service_test` (parses a **real captured backend response** saved in `test/fixtures/`, Arabic query encoding, 422 handling), `search_bloc_test`, `search_page_test`, `login_bloc_test`, `login_screen_test`, helpers in `test/helpers/`. Widget tests load the real ReadexPro font so overflow checks are representative.
- **Laravel**: `php artisan test` 2/2; `php -l` clean; route table checked.
- **Live end-to-end** (real Flutter app, web target, against the real backend on `192.168.1.9:8000`, driven in the built-in browser): Home loads; Search tab; keyword "sultan" → 1 result; Hotels chip keeps the typed text → "No results found"; city Aleppo → none, Damascus → 3; sort Name (A-Z) reorders; guest → "Sign in" → empty-field message → wrong password ("Invalid credentials") → correct password → back on the same results with prices shown. Request URLs confirmed from the app's console log.
- **Not tested**: on a physical phone/emulator (no device attached; LDPlayer wasn't running); the Milestone 2 `integration_test` was not re-run.

### Remaining / flagged
- Prices are hidden only client-side; the API still returns them to guests; the Home Offers cards still show prices to guests (Known Bugs #16).
- Favorites and Profile tabs remain static (no API) — not converted because they have no flows to convert yet.

---

## 2026-10-01 — Guest browsing routes fixed (province/place details required login)

**Type**: Backend bug fix. `routes/api.php` registered `GET /api/provinces/{id}` twice; Laravel uses the *first* match and the first one (via `Route::apiResource('provinces', …)`) sat inside `auth:sanctum`, so the "public" duplicates below it were dead code and **province list/detail and `GET /api/places/{id}` all required login**.
- `apiResource('provinces')` limited to `store`, `update`, `destroy` (still auth-protected, same URIs/names); `places/{id}` and the provinces reads are in the single public group; a fully redundant second route group was deleted.
- Verified live: `GET /api/provinces/3`, `/api/provinces`, `/api/places/1` → 200 without a token; `POST /api/provinces` → 401. Tests 2/2. No response shape changed. Resolves Known Bugs #2 and #14.

---

## 2026-09-25 — API image fields return relative paths

**Type**: Backend change requested by the project owner. Audited every place the API returns an image: only the four Resource classes build image values (`OfferResource.image`, `PlaceResource.images[]`, `ProvinceResource.image`, `UserResource.profile_image`); all now return `/storage/<path>` (never `http://…`/an IP). Endpoints that bypass the Resources (`PlaceController@index`, `RatingController` lists) already returned raw relative paths. Verified live on offers/provinces. Trade-off noted: the hard-coded `/storage/` prefix assumes local-disk storage (revisit if S3-compatible storage is adopted). The Flutter app prepends `getBaseUrl()`.
- (2026-09-15, superseded the same month: `OfferResource` briefly returned full URLs via `Storage::disk('public')->url()`.)

---

## 2026-09-15 — Neon attempt abandoned; S3 adapter added

- **Neon PostgreSQL**: connection to the provided database failed ("server closed the connection unexpectedly") after fixing a real bug (a leftover `DB_PORT=3306` in `.env` overrode the implicit Postgres port); at the project owner's direction work stopped and the local `pdo_pgsql` PHP extension was **re-disabled**. **No migration was run** against Neon and the connection string was never written to any file. Local development stays on MySQL.
- **`composer.json` / `composer.lock`**: added `league/flysystem-aws-s3-v3` (required for Laravel's `s3` disk; additive, unused until `FILESYSTEM_PUBLIC_DRIVER=s3`).

---

## 2026-07-25 — Phase 4: GitHub Push Verified; Production Deployment Plan Written

**Type**: Documentation and verification only — no code changes, no API changes, no accounts created, nothing deployed. Project owner confirmed they pushed the workspace to GitHub and requested a full deployment plan before any external action.

### Verified (not taken on trust)

- **The push actually landed**: `git fetch origin` succeeded (no auth prompt this time — likely a cached credential from the project owner's own push), then `git log origin/main` compared against local `main` — both at commit `6baf04c`, confirming they're identical.
- **Repository contents, checked against the real pushed tree** (`git ls-tree -r origin/main`), not just the pre-push local audit: 319 files total; `massar/`, `massar_backend/`, and `docs/` all present at the top level; zero `.env` files; zero `backups/` directory; no build artifacts.

### Added

- **`docs/DEPLOYMENT_PLAN.md`** — the requested production deployment roadmap, covering:
  - **Backend**: Render Root Directory (`massar_backend` — the critical monorepo-specific setting), build/start commands, full env var list, and why migrations should run manually on first deploy rather than automatically on every boot (Postgres-specific migration behavior is unverified locally — no `pdo_pgsql` driver available in this environment — stated as a real unknown, not assumed safe).
  - **Database**: MySQL→PostgreSQL mapping (no code change needed — `config/database.php` already ships both), migration compatibility (already verified in Phase 1 audit, migration-by-migration), seeding/admin rotation.
  - **API verification**: an endpoint checklist that explicitly separates "verify the backend works over HTTPS" (achievable for every endpoint via direct API calls) from "verify it in the Flutter app" (only possible for Offers today — Provinces, Places, Favorites, Search, and Ratings have no Flutter UI yet, regardless of where the backend is hosted).
  - **Flutter integration**: the precise one-line/one-file change needed in `local_host.dart` (not made yet), plus an explicit, honest callout that the "guest cannot see prices until sign-in" and "resume action after sign-in" checks requested cannot be verified yet because **Milestone 3 (Guest Mode price-masking) has not been implemented** — deployment does not close that gap, and this plan does not attempt to close it either, since that would be an unauthorized scope expansion into feature code.
  - **Execution order with 9 explicit approval gates**, distinguishing steps that need the project owner's direct action (account creation) from steps the assistant could execute once approved.

### Explicitly not done

- No Render or Neon account was created (per explicit instruction).
- No application code was modified (per explicit instruction) — including `local_host.dart`, which the plan describes changing but does not change.
- No API was changed.

---

## 2026-07-25 — Monorepo Initialized and Committed; Push Handed to Project Owner

**Type**: Local git repository setup. Project owner provided the GitHub repository (`https://github.com/Moaz-alnahas/massar_workspace.git`) and requested the workspace be initialized, reviewed, committed, and pushed as a single repository — each command explained beforehand and verified after, per their explicit instruction.

### Done

1. **`git init` at the workspace root only** (`massar_workspace/`). Verified: `git rev-parse --is-inside-work-tree` returned `true`; explicitly confirmed no `.git` exists inside `massar/` or `massar_backend/` (would violate the single-repo requirement).
2. **Default branch set to `main`** (explicit, not left to installation default).
3. **Full dry-run review before staging anything** (`git add -A -n`): 319 files across `massar/` (182), `massar_backend/` (124), `docs/` (12), and the root `.gitignore` (1). Specifically checked and confirmed clean: no `.env` (only `.env.example`, a safe template), no `backups/`, no `vendor/`/`node_modules/`/`build/`/`.dart_tool/`, no compiled Blade view cache. `git check-ignore -v massar_backend/.env` confirmed the real `.env` is actively excluded, not just absent by coincidence.
4. **Staged and committed** — `git diff --cached --name-only` count matched the dry-run count exactly (319) before committing, with one final `.env` grep against the staged list. Commit `6baf04c` on branch `main`.
5. **Remote added**: `origin` → `https://github.com/Moaz-alnahas/massar_workspace.git`.
6. **Push attempted and failed**: no git credential helper is configured in this environment (`git config --global credential.helper` returns empty) and no SSH key exists (`~/.ssh/` absent, SSH auth test returned "Permission denied (publickey)"). `git push -u origin main` was run with a bounded 20-second timeout rather than left to hang indefinitely; it timed out (exit 124) waiting for interactive credentials. Given the choice between providing a Personal Access Token, configuring Git Credential Manager for an interactive browser login, or pushing it themselves, **the project owner chose to push it themselves** from their own terminal, using the already-prepared local commit and remote.

### Explicitly not done

- **The actual push to GitHub has not happened yet** (as of this entry) — it's the project owner's action to take. This will be verified and this entry (or a follow-up one) updated once confirmed, rather than assumed.
- No Render or Neon work — explicitly out of scope until after the push is confirmed and approved.
- No Flutter or Laravel code was modified as part of this git setup, per the project owner's constraint ("do not modify Flutter or Laravel code unless required to complete the Git setup safely") — none of it was required.

---

## 2026-07-24 — Repository Structure Correction: Single Monorepo

**Type**: Local repository change (reversal) + documentation update. Project owner explicitly requested a single Git repository for the entire workspace (`massar/` + `massar_backend/` together) instead of a backend-only repository.

### Removed

- **The `massar_backend`-only git repository** (initialized earlier the same day, commit `e540eeb`). Confirmed it had no remotes configured (`git remote -v` returned nothing) before removing — it was never pushed anywhere, so this had zero external effect. Deleted via `rm -rf massar_backend/.git`.

### Added

- **`massar_workspace/.gitignore`** (new, workspace-root level) — prepared ahead of the eventual first commit specifically to exclude `/backups/` (contains a point-in-time snapshot of `massar_backend/.env` with a real local database password, taken during Milestone 1) and local tool-config directories (`.claude/`, `.vscode/`, `.idea/`). `massar/.gitignore` and `massar_backend/.gitignore` continue to apply automatically as nested `.gitignore` files once this becomes one repository — no consolidation was needed for those.

### Changed

- **`docs/DEPLOYMENT_GUIDE.md`**: rewritten for the single-monorepo structure. Most significantly, Step 3 (Render Web Service) now specifies **Root Directory = `massar_backend`** as a required, non-default setting — a monorepo means Render must be told explicitly which subdirectory to build from, whereas the previous (backend-only-repo) version of this guide could leave that field blank. Step 1 (GitHub) now describes creating the repo at the workspace root and running `git init`/`add`/`commit`/`push` from there.
- **`docs/PRODUCTION_STATUS.md`**: updated to reflect that no git repository currently exists anywhere in the workspace, that this was a deliberate correction (not an error being covered up), and that the project owner is creating the GitHub repository — work is explicitly paused until that exists, per their instruction.

### Verified

- `git remote -v` (before removal): confirmed empty, i.e. no remote was ever configured for the removed repository.
- Directory listing after removal: `massar_backend/.git` confirmed gone; `git status` from that directory now correctly reports "not a git repository," matching the workspace's original (pre-Phase-3) state.

### Explicitly not done in this entry

- No `git init` was run at the workspace root — the project owner instructed to wait until they create the GitHub repository first. The workspace-root `.gitignore` was prepared in advance specifically so that whenever `git init` does happen, the `backups/` exclusion is already in place before the first `git add`.
- No code files were touched — this entry is entirely about repository structure and documentation.

---

## 2026-07-24 — Production Prep Phase 3: Production Configuration + Local Git Repository

**Type**: Code/config change (backend only) plus local repository setup. Requested goal was full deployment (GitHub push, Render service, Neon database); actually completed was everything achievable without external platform credentials — see [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md) for the explicit "not done and why" list. Backups taken before editing `.env.example` again.

**Backup location**: `backups/phase3-production-config_2026-07-24/massar_backend/`.

### Added

- **`config/cors.php`** (new file) — no CORS config existed previously, meaning behavior was implicit/framework-default rather than defined. Added explicit, environment-driven config: `allowed_origins` reads from `CORS_ALLOWED_ORIGINS` (comma-separated, defaults to `*`), `supports_credentials => false` (correct for this app's token-based Sanctum auth, not cookie-based SPA auth). Zero impact on the Flutter app (not subject to CORS) or the same-origin admin dashboard; only matters for a future browser-based/cross-origin consumer.
- **`storage/framework/views/.gitignore`** — found and fixed a real gap while preparing to commit: this directory was missing the same cache-exclusion placeholder (`*` / `!.gitignore`) its sibling directories (`sessions/`, `testing/`) already had, meaning ~69 compiled Blade cache files would have been committed as if they were source. Matches Laravel's own convention exactly, copied from the sibling files.

### Changed

- **`.env.example`**: documented (as commented, inactive examples — no default value changed) `SESSION_SECURE_COOKIE=true` (for HTTPS-only admin session cookies in production), `LOG_CHANNEL=stderr` (so logs reach Render's log viewer instead of a local file that's invisible and wiped on restart — the channel itself already existed in `config/logging.php`, unmodified), and `CORS_ALLOWED_ORIGINS`.

### Local repository

- **Initialized a git repository in `massar_backend/`** (this workspace had none anywhere before). One clean initial commit (`e540eeb`, 124 files).
  **Verified before committing, not assumed**: ran `git status`/`git add -A -n` to review every file that would be staged; confirmed `.env` is excluded (`git check-ignore -v .env`); confirmed `vendor/`/`node_modules/` excluded; grepped the pre-existing docs and Postman collection for the real local DB password (not found), realistic-looking bearer tokens (only found placeholder examples like `1|abcdef123456789012345678901234567890`), and the seeded admin password (found only in already-documented, already-flagged locations — not an accidental leak).
- **Did not** push to any remote — no GitHub repository exists to push to, and this environment has no `gh` CLI or GitHub token.

### Explicitly NOT done in this entry (tooling/credential gap, not a scope decision)

Verified directly (checked `gh`, `render`, `neonctl` command availability — none installed, confirmed via `which`/version checks) before writing anything about this, rather than assumed:

- Push to GitHub — no repo exists remotely, no `gh` CLI/token available.
- Configure a Render Web Service — no Render CLI/API token available.
- Configure a Neon PostgreSQL database — no Neon CLI/API token available.
- Configure environment variables on Render, run migrations against a real Neon database, or perform any of the requested post-deploy verification (storage, Sanctum, every endpoint, login, guest mode, favorites, search, ratings, offers, provinces, places, HTTPS, CORS, database connectivity) — all depend on a live deployment existing first, which it does not.

[DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) was written as the exact runbook for these remaining steps, and [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md) as the factual record of what has and hasn't happened — specifically so "prepared" is never confused with "deployed" in this project's documentation.

### Verified

- `php -l config/cors.php`: no syntax errors.
- `php artisan tinker --execute="print_r(config('cors'))"`: config loads correctly with expected values.
- `php artisan test`: 2/2 passing, no regressions.
- Git commit contents double-checked post-commit (`git show --stat HEAD`) to confirm no `.env` or secret made it in.

---

## 2026-07-24 — Production Prep Phase 2: Render/Neon Deployment Blockers Resolved

**Type**: Code change (backend only). Approved by project owner with explicit constraints: no cloud-provider lock-in, env-var-only configurability, local storage behavior unchanged, MySQL compatibility kept alongside PostgreSQL, no controller changes unless absolutely required, no API response changes, no unnecessary complexity. Backups of all modified/removed files were taken first; every claim below was verified, not assumed.

**Backup location**: `backups/phase2-production-prep_2026-07-24/massar_backend/`.

### Fixed — Deployment Blocker 1: duplicate `sessions` table migration

- **Removed** `database/migrations/2026_03_22_231253_create_sessions_table.php`. The `sessions` table was already created inline inside `0001_01_01_000000_create_users_table.php`; on a genuinely fresh database (exactly what a new Neon project is), running migrations in order hit `CREATE TABLE sessions` twice and failed on the second attempt.
  **Verified, not assumed**: reproduced the failure first against a disposable MySQL database (`massar_migration_test`) — confirmed `SQLSTATE[42S01]: ... Table 'sessions' already exists` — then removed the file and reran `migrate:fresh` against the same disposable database end-to-end successfully (all 11 remaining migrations completed), and confirmed the resulting `sessions` table has the correct columns (`id, user_id, ip_address, user_agent, payload, last_activity`). The disposable database was dropped after verification; no changes were made to the real local dev database.
  **Impact**: none on existing functionality or the current local dev database (whose migration-tracking table already recorded both migrations as run — nothing retroactively changes there). This exclusively fixes the fresh-install path, which is what the first Neon deployment will exercise.

### Fixed — Deployment Blocker 2: storage locked to local disk

- **`config/filesystems.php`**: the `public` disk's `driver` is now `env('FILESYSTEM_PUBLIC_DRIVER', 'local')` instead of the hardcoded string `'local'`. Defaults to identical behavior (same `root`, same `url` derivation from `APP_URL`) when the new env var is unset. When set to `s3`, the disk picks up `FILESYSTEM_PUBLIC_{KEY,SECRET,REGION,BUCKET,ENDPOINT,USE_PATH_STYLE,URL}` (falling back to Laravel's standard `AWS_*` names if those aren't set), which works against **any S3-compatible provider** — AWS S3, Cloudflare R2, DigitalOcean Spaces, MinIO, Backblaze B2 — since they all implement the same S3 API and only differ by endpoint/credentials. No provider is hardcoded or preferred in code.
- **`app/Http/Resources/{User,Offer,Province,Place}Resource.php`**: changed image URL generation from the hand-built `url('storage/' . $path)` to `Storage::disk('public')->url($path)`. This was **not originally in scope** but turned out to be required: `url()` always concatenates `APP_URL + '/storage/' + path` regardless of which disk driver is actually configured, so it would silently produce a broken (local-disk-shaped) URL even after the disk itself was switched to S3. `Storage::disk(...)->url()` asks the disk for its own correct URL, so it automatically does the right thing for either driver. This is a one-time fix, not a "controller" change (Resources are response transformers, not controllers) and was flagged to the project owner as required before implementing, per their explicit "explain why, before each change" instruction.
  **Verified, not assumed**: confirmed via `php artisan tinker` that `url('storage/test/image.jpg')` and `Storage::disk('public')->url('test/image.jpg')` produce **byte-identical** output under the current (unchanged) local-disk configuration. Also hit the real running `GET /api/offers` endpoint against the real local dev database before finalizing — response shape and the `image`/`min_price`/etc. fields are unchanged from prior runs recorded earlier in this changelog.
  **API impact**: none today — same output, same field names, same JSON shape. The only thing that changes is that switching `FILESYSTEM_PUBLIC_DRIVER` in the future will now correctly produce working image URLs instead of broken ones.

### Added — reverse-proxy trust for Render

- **`bootstrap/app.php`**: added `$middleware->trustProxies(at: '*')`. Render (like most PaaS) terminates TLS at an edge proxy and forwards plain HTTP internally with `X-Forwarded-*` headers; without this, Laravel can misdetect the request as HTTP even when the real client connection was HTTPS, affecting URL generation and secure-cookie logic. No effect when running locally without a proxy in front of `php artisan serve`.

### Documented — `.env.example`

- Added commented example blocks (no real values) for: a PostgreSQL `DB_CONNECTION=pgsql` configuration (including the option to use a single `DB_URL` connection string, as Neon and most managed Postgres providers issue), and the new `FILESYSTEM_PUBLIC_*` storage variables. **No existing default value in `.env.example` was changed** — a fresh local clone still gets `sqlite` + local disk storage exactly as before; these are documented, opt-in alternatives only.

### Verified

- `php -l` on all 6 modified PHP files: no syntax errors.
- `php artisan test`: 2/2 passing, no regressions.
- `php artisan route:list --path=api`: all 27 routes intact, unchanged from before this change set (confirmed against the same count/shape recorded during the 2026-07-14 API Audit).
- Live `GET /api/offers` against the real local dev database: response shape unchanged (`status`/`message`/`data` envelope, all fields present, image URL pattern identical).
- Migration fix verified end-to-end against a disposable database (see above), not just read through.

### Explicitly out of scope for this entry (not touched)

- No cloud storage provider was actually provisioned or connected — this entry makes the *capability* to switch providers correct and available via env vars; Phase 4/5 (actually creating a Neon database and an S3-compatible bucket, and pointing production env vars at them) has not happened yet.
- `config/cors.php`, `SESSION_SECURE_COOKIE`, `LOG_CHANNEL=stderr`, and generating a fresh production `APP_KEY` were flagged in [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md) but are Phase 3 scope, not done here.
- No Flutter files were touched.
- `routes/api.php` and every controller were left untouched — the two required backend fixes lived entirely in a migration file, a config file, and 4 response-transformer (Resource) classes.

---

## 2026-07-24 — Milestone 2: Wire Flutter Authentication to the Real API

**Type**: Code change (Flutter only — no backend files touched). Approved by project owner prior to implementation, with an expanded scope beyond the original plan (also required: caching the authenticated user, not just the token; verifying restart-persistence; verifying logout clears everything; verifying guest browsing and the redirect-and-resume pattern still work). Backups of all modified pre-existing files were taken first.

**Backup location**: `backups/milestone-2_2026-07-14/massar/` (mirrors original relative paths; verified byte-identical to pre-change originals before editing).

### Added

- **`massar/lib/app/core/auth/auth_user.dart`** — new `AuthUser` model (`id`, `name`, `email`, `provider`, `profileImage`) with `fromJson`/`toJson`, matching the shape of the `user` object already returned by `POST /api/auth/login`. No backend change needed — this only consumes an existing response field (`data.user`) the client previously ignored.
- **`massar/lib/app/core/auth/auth_service.dart`** — new `AuthService` wrapping `DioService` for `login()` (returns a `(String token, AuthUser user)` record) and `logout()` (calls `POST /api/auth/logout` with `requiresAuth: true`).
- **`massar/lib/app/core/auth/auth_repository.dart`** — thin `AuthRepository` over `AuthService`, following the existing `OfferRepository`/`OfferService` pattern already used for offers — no new architectural layer introduced, just the same one applied to a second feature.
- **`massar/integration_test/auth_flow_test.dart`** — new on-device integration test exercising the complete flow against a live backend: guest browsing (no token attached) → open Login → enter credentials (via `WidgetTester.enterText`, not OS input — see note below) → submit → assert token *and* user are persisted → assert the UI reactively shows the logged-in state → assert the token is attached to a subsequent authenticated call → simulate a restart via a fresh `AppBloc` and assert it resolves straight to `IsLoggedIn` from persisted storage → dispatch logout → assert token, cached user, and login flag are all cleared → assert the UI reactively returns to guest state.
- **`integration_test` added to `pubspec.yaml` dev_dependencies`** (SDK-bundled with Flutter, no version pin needed) — required to run the test above.

### Changed

- **`massar/lib/app/core/secure_storage/secure_storage.dart`**
  Added `_keyUser` + `setUser()`/`getUser()` to persist the authenticated user's JSON alongside the existing token/login-flag keys. Fixed `logout()` to delete the token and cached user in addition to the login flag — previously it only cleared the login flag, leaving a stale token in storage after logout (Known Bug #6).
- **`massar/lib/app/core/bloc/app_bloc.dart`**
  `AppBloc` now takes an `AuthRepository` constructor parameter. `_onLogout` calls `authRepository.logout()` (best-effort — wrapped in try/catch so a failed network revoke never leaves the user stuck logged in) before clearing local storage.
- **`massar/lib/app/presentation/login_screen/view/login_screen.dart`**
  Converted to a `StatefulWidget` with email/password controllers, a loading state, and inline error display. The submit button now calls `AuthRepository.login()`, persists the returned token and user via `SecureStorage`, dispatches `LoginRequested()`, and pops back to the previous screen — replacing the old mock that just flipped a local boolean with no API call (Known Bug #5).
- **`massar/lib/app/core/network/dio_service.dart`**
  Added `requiresAuth` parameter to `put()` and `delete()` (previously only `get()`/`post()` supported it), so authenticated PUT/DELETE calls can attach a bearer token at all (Known Bug #8). No change to the request/response format of any existing call site — the parameter defaults to `false`, matching prior behavior exactly for every caller that doesn't pass it.
- **`massar/lib/app/core/di.dart`**
  Registered `AuthService`/`AuthRepository` with GetIt, following the existing registration pattern for `OfferService`/`OfferRepository`. No existing registrations were changed.
- **`massar/lib/main.dart`**
  `AppBloc()` construction updated to `AppBloc(locator<AuthRepository>())` to match the new constructor signature.
- **`massar/lib/app/presentation/splash_screen/splash_screen.dart`** — *no change was needed*: this file already listened for `IsLoggedIn`/`IsNotLoggedIn` but both branches routed to `/home`, which — per [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3 Guest Mode — is actually correct (browsing is meant to be anonymous-friendly, so both a logged-in and logged-out user land on the same Home screen). Known Bug #7 is closed as **no defect found on inspection**: the original bug report assumed both branches converging on `/home` was itself the bug, but Home already reactively renders differently for each auth state via `BlocBuilder<AppBloc, AppState>` (confirmed in `home_page.dart`), so no fix was required beyond what Milestone 2 already delivers (a real state to react to).

### Verified

- `flutter analyze` (whole project): **0 errors**, 30 pre-existing lint *infos* (print statements, deprecated `withOpacity`, naming conventions) — none introduced by this milestone, none in the changed files' new logic.
- `php artisan test` (backend, unaffected but re-run per the mandatory checklist): 2/2 passing, no regressions.
- `integration_test/auth_flow_test.dart` run against a live local backend (`php artisan serve` + LDPlayer Android emulator bridged to the host's LAN IP, since the app's debug base URL `10.0.2.2:8000` is an Android-Studio-emulator-only convention that doesn't resolve on LDPlayer — the base URL was **temporarily** overridden to the host's real LAN IP for this test only, then reverted to the original `10.0.2.2:8000` value afterward; confirmed byte-identical to the pre-change original via `diff`):
  - **First run**: every scripted step executed successfully against the real backend — guest offers request with no auth header, real login returning a real token+user, token correctly attached on a subsequent authenticated call (`logout()`), a fresh `AppBloc` resolving directly to `IsLoggedIn` from persisted storage (restart-persistence), and a final logout correctly clearing token/user/flag and reverting the UI to guest state. The run was reported as **failed** only because of 3 unrelated `NetworkImageLoadException`s (a pre-existing 404 on a seeded offer's image file in backend storage, nothing to do with auth) being caught by Flutter's test-zone error collector; the test file was patched to filter that specific exception class.
  - **Second run** (after the LDPlayer instance was closed and relaunched mid-session): failed with a connection timeout on the very first request. Diagnosed as a genuine local network/environment issue, not a code defect — `adb shell ping` from the emulator to the host showed 100% packet loss, consistent with the host's active ProtonVPN (WireGuard) tunnel interfering with LDPlayer's bridged network adapter right after a fresh boot.
  - **Decision (project owner, 2026-07-24)**: rather than continue debugging local VPN/emulator networking, a clean fully-passing on-device run is **deferred until the backend is deployed and reachable over a real HTTPS URL** — see [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md) and the Render/Neon deployment work now underway. The integration test is committed and ready to rerun against the deployed backend once available.
- **Note on manual UI testing**: OS-level text input injection (`adb shell input text` / discrete `keyevent`s) did not reach the app's `TextField`s on this LDPlayer image — diagnosed via `adb shell dumpsys input_method` as the bundled default IME being a Pinyin (Chinese) composition engine with no ASCII-passthrough alternative installed, not an app defect. `WidgetTester.enterText()` was used instead, which drives the same underlying `TextEditingController` the OS keyboard would, bypassing the IME entirely — arguably a more reliable verification method than OS input injection regardless of the underlying cause.

### Explicitly out of scope for this entry (not touched)

- No backend files were modified (per the project owner's explicit constraint for this milestone).
- `POST /api/auth/guest` (Known Bug #18, confirmed broken during the API Audit) was **not** wired into the Flutter client — it remains excluded from scope until the open product question about whether it's needed under the Guest Mode rule is resolved.
- `print()`-based logging of tokens/request bodies (Known Bug #9) was **not** removed — existing `di.dart`/`dio_service.dart` print statements were reused as-is (the file was touched only to add `requiresAuth` support), not expanded or cleaned up, since that cleanup wasn't part of the approved scope.
- The generic "guest taps a restricted action → login → auto-resume" gate was verified for the one entry point that already exists in the shipped app (`HomePage`'s AppBar `LoginBtn`/avatar swap, which is `BlocBuilder`-driven and required no new code to work correctly). Building this as a reusable helper for *future* restricted actions (Favorite, Rate, Edit Profile) that don't have UI yet remains Milestone 3/4/5/8 scope, per [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md).

---

## 2026-07-14 — Documentation: Complete API Audit (pre-Milestone 2)

**Type**: Documentation and verification only, no code changes. Verification used one temporary local `php artisan serve` instance and a handful of unauthenticated `curl` GETs against it (read-only, no data modified); the server was stopped immediately after.

- Created [API_AUDIT.md](API_AUDIT.md): a full endpoint-by-endpoint audit of every API route (implemented/routed/used-by-Flutter/planned/format/auth/middleware/security), a disposition for all 12 controller methods that are implemented but not routed, and a routing-precedence investigation.
- **New findings, not previously documented**:
  - `GET /api/provinces/{id}` requires authentication in practice (verified live, 401 unauthenticated) despite an apparently-public route declaration existing in source — caused by Laravel resolving a duplicate `auth:sanctum`-protected route (registered earlier, via `apiResource`, under parameter name `{province}`) ahead of the later public one (parameter name `{id}`), because the two are treated as distinct dynamic patterns rather than deduplicated.
  - No route exists for creating, updating, or deleting an Offer via the API — only `GET /api/offers` is registered. `OfferController::store/show/update/destroy` are fully implemented but unreachable.
  - `POST /api/auth/guest` is completely broken — it queries/writes a `device_id` column that does not exist anywhere in the `users` schema (checked all three relevant migrations and the model's `$fillable`). Every call throws a database error; this endpoint has never worked.
  - `GET /api/places` (list) and `GET /api/places/{id}` (detail) return differently-shaped JSON for the same resource — `index()` returns the raw Eloquent paginator while `show()` uses `PlaceResource`, so e.g. `images` is relative storage paths in one and full URLs in the other.
  - `SanitizeInput` middleware applies `strip_tags()` + `htmlspecialchars()` to every string field on every API request with no allowlist, including passwords — self-consistent for login (both sides transform the same way) but will corrupt any stored text containing `&`, `'`, `"`, `<`, `>` (e.g. a place name like "Mario's Pizza") since Flutter does not HTML-decode rendered text.
- **Corrections applied to [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §9** to fix three factual inaccuracies the audit surfaced: `GET /provinces/{id}` auth column (was `none`, corrected to reflect actual auth-required behavior), the Offers table (removed an incorrectly-listed `POST /offers` routed entry), and the Ratings table (`userRatings`/`placeRatings` were hedged as "confirm before use," now confirmed definitively unrouted).
- No corrections were made to [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md), which is treated as a point-in-time snapshot; this audit supersedes it for the specific facts above.

---

## 2026-07-14 — Milestone 1: Critical Bug & Security Cleanup

**Type**: Code change (backend only). Approved by project owner prior to implementation; backups of all modified/removed files were taken first.

**Backup location**: `backups/milestone-1_2026-07-14/massar_backend/` (mirrors the original relative paths of every file touched below; verified byte-identical to the pre-change originals before any edit was made).

### Fixed

- **`RatingController::destroy()` crash** — `massar_backend/app/Http/Controllers/Api/RatingController.php`
  The method was missing its `Request $request` parameter while referencing `$request->user()->id` in the ownership check, so `DELETE /api/ratings/{id}` threw an undefined-variable error on every call. Added the parameter, matching the exact signature pattern already used correctly by `update(Request $request, string $id)` two methods above it in the same file.
  **Verified**: `php -l` syntax check passed; `php artisan route:list --path=ratings` confirms the route still resolves to `Api\RatingController@destroy` correctly; the existing (stub) test suite still passes (`php artisan test`, 2 passed). No new automated regression test was added — writing real Feature test coverage for this endpoint is explicitly Milestone 13 scope, not Milestone 1.
  **API impact**: None — no request or response shape changed; the endpoint now works as originally intended instead of crashing.

- **`APP_DEBUG=true`** — `massar_backend/.env`
  Changed to `false`. Initially considered out of scope for this file since `APP_ENV=local` suggests a pure local-dev file where disabling debug output would only hurt development with no security benefit — but the earlier analysis noted the Flutter release build points at this same server via a LAN IP (`172.26.167.231:8000`, see [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md) §13), meaning this "local" server is already bound to a network-reachable address, not just `localhost`. Given that, leaving debug output on was a real exposure, not a theoretical one, so the change was made.

### Removed

- **`massar_backend/diagnostic.php`** — deleted (backed up first).
  An unauthenticated diagnostic script that dumps Laravel version/env/DB-connection status and checks for Filament resource files that do not exist anywhere in this codebase (this project's admin interface is server-rendered Blade, not Filament) — confirming the script is leftover debug tooling from an abandoned approach, not part of the working system.
  **Correction to the original analysis**: the file lived at the project root (`massar_backend/diagnostic.php`), *not* inside `public/`. In a correctly configured Laravel deployment (web root pointed at `public/`), this file was never actually web-reachable — the original "unauthenticated endpoint in the webroot" framing overstated the exposure. It's still correct to remove it: it's dead code with no legitimate use, and removing it eliminates any risk from a future server misconfiguration.

### Verified, no change needed

- **`massar_backend/.gitignore`** already lists `.env` (line 3) — no edit required.
- **`massar_backend/.env.example`** already has `APP_DEBUG=true` as a *template* default with no real secrets (`DB_CONNECTION=sqlite`, all other credential fields blank/commented) — safe as-is; not a leak.
- **No git repository exists anywhere in this workspace** (confirmed via `git rev-parse --is-inside-work-tree`, which failed at every directory level). This corrects a framing point in the original [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md): `.env` was never actually "committed to the repository" in the version-control sense, since there is no version control here at all. The real risk is simply that a file with a live DB password sits in plaintext on disk — worth fixing, but the mechanism and urgency differ from a leaked git history.

### Deferred / Manual Follow-Up (not fixed — requires a decision or access outside a code edit)

Per the instruction to document rather than silently fix things outside a clean scope, two Milestone 1 items were **not** completed automatically:

1. **Rotating the local MySQL password in `.env` (`DB_PASSWORD=moaz4442884.m`)**. Editing this value in `.env` alone would break the running application unless the actual MySQL user's password is changed in lockstep — that's a database-server operation, not a file edit, and doing it without coordinating both sides risks locking the app out of its own database. **Action needed from the project owner**: rotate the MySQL user's password directly (or provision a new DB user), then update `.env` to match.
2. **Rotating the seeded admin account** (`admin@syria-tourism.com` / `admin123` in `database/seeders/AdminSeeder.php`). There is no code change that meaningfully "rotates" this — the seeder is a local-dev convenience, and hardcoding a different password would still be a hardcoded password. **Action needed from the project owner**: before this app is ever run anywhere beyond local development, either change the admin password directly in that environment's database (not by re-running the seeder) or update the seeder to source the password from an environment variable with no committed default — the latter would be a legitimate future code change but was intentionally not made here since it wasn't part of the approved Milestone 1 scope and touches how admin provisioning works, which is worth its own review rather than a drive-by edit.

Both are called out in [CURRENT_STATUS.md](CURRENT_STATUS.md) Known Bugs (#17) and Next Priority so they aren't lost before Milestone 2 begins.

### Explicitly out of scope for this entry (not touched)

Nothing else was modified. In particular, no Flutter files, no other backend controllers, no routes, no models, and no other `.env` values were changed.

---

## 2026-07-14 — Documentation: Guest Mode Business Rule

**Type**: Documentation only, no code changes.

- Updated [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3 with the full Guest Mode business rule (what guests can browse, price-hiding behavior, restricted actions, sign-in-then-resume UX pattern), plus cross-references added to the Restaurant, Hotel, Offers, Favorites, Ratings, Search, and Profile flow sections.
- Updated [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) with a new "Guest Mode & Price Visibility Rules" subsection under §10 Authentication Flow, updated API documentation table entries (flagging that `GET /api/places/{id}` and `/api/search*` currently and incorrectly require auth), updated Response Format (§16) and Security Rules (§18) to reflect server-side price masking as a requirement.
- Re-evaluated [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md): inserted a new **Milestone 3 — Guest Mode Access & Price Visibility Enforcement**, renumbering what were Milestones 3–12 to 4–13. Cross-references and dependency notes were updated throughout to reflect the new ordering and the fact that Search (now Milestone 6) and place detail browsing no longer depend on authentication at all, only on Milestone 3's public-access fix.
- Updated [CURRENT_STATUS.md](CURRENT_STATUS.md) milestone number references to match, added three new Known Bugs entries (#14–16) for the two incorrectly-gated endpoints and the absence of any price-masking logic, and flagged that the already-shipped Offers screen needs rework once Milestone 3 lands.

---

## 2026-07-14 — Documentation: Initial Analysis & Planning Set

**Type**: Documentation only, no code changes.

Created the full documentation set from scratch by reading the entire codebase (both `massar/` Flutter app and `massar_backend/` Laravel API):

- [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md) — full architecture, schema, endpoint, bug, and security analysis.
- [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) — official technical reference (architecture, schema, API docs, conventions, security rules).
- [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) — business-perspective walkthrough of every user flow.
- [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) — prioritized milestone roadmap.
- [CURRENT_STATUS.md](CURRENT_STATUS.md) — feature-by-feature status checklist, known bugs, technical debt.
- [AI_RULES.md](AI_RULES.md) — working rules for AI-assisted development on this project.

---

*New entries go at the top. Each entry should name the milestone (if any), what changed and why, what was verified, and anything explicitly deferred.*
