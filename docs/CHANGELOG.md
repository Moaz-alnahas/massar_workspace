# Massar — Changelog

> Chronological record of implemented changes, ordered newest first. Each entry references the [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) milestone it belongs to. Documentation-only updates (analysis, planning) are noted separately from actual code changes.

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
