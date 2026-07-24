# Massar — Current Status

> Snapshot of what's actually built vs. not, as of 2026-07-24 (updated after Production Prep Phase 2). **This file must be updated after every completed task** (see [AI_RULES.md](AI_RULES.md)). Status values: `Not started` / `In progress` / `Backend only` / `Flutter only` / `Complete` / `Broken`.

---

## Authentication
- **Backend**: Implemented — register, login, guest login, Google/Facebook social login, logout (token revoke), profile view/update, change password. Session-based admin login separate, role-gated.
- **Flutter**: **Implemented 2026-07-24 (Milestone 2)** — `LoginScreen` calls the real `POST /api/auth/login` via a new `AuthRepository`/`AuthService`; on success the token *and* the authenticated user are both persisted via `SecureStorage` (`setToken`/`setUser`); `SplashScreen`'s `IsLoggedIn`/`IsNotLoggedIn` distinction now actually drives app state (`AppBloc`); logout calls `POST /api/auth/logout` (best-effort) and then clears the token, cached user, *and* login flag together, fixing the old partial-logout bug; `DioService.put()`/`.delete()` now accept `requiresAuth` so authenticated writes are possible. See [CHANGELOG.md](CHANGELOG.md) for the full file list.
- **API**: `POST /api/auth/{register,login,logout}`, `GET/PUT /api/auth/profile`, `POST /api/auth/change-password`, Google/Facebook OAuth redirect+callback — all implemented, reachable, and now actually consumed by the client for login/logout. `POST /api/auth/guest` remains **confirmed broken** — see Known Bugs #18; intentionally excluded from Milestone 2's Flutter work until resolved.
- **Testing**: `flutter analyze` — 0 errors. `php artisan test` — 2/2 passing, no regressions. A new `integration_test/auth_flow_test.dart` was added that drives the real widget tree (login → token/user persistence → token attached to an authenticated request → restart-persistence via a fresh `AppBloc` → logout clears token+user+flag → UI reverts to guest state) against a real local backend. It ran to a fully successful conclusion once (every scripted step and assertion executed and passed); a second run failed solely due to a local network/VPN environment issue (LDPlayer's bridged adapter unreachable after a restart, confirmed via 100% ICMP packet loss — not a code defect). Per project owner's decision (2026-07-24), a clean confirmed-passing on-device run is **deferred until the backend is deployed and reachable over HTTPS**, since that removes the LAN-IP/emulator-networking dependency entirely.
- **Status**: **Implemented, functionally verified, full on-device confirmation deferred.** Guest login (`POST /api/auth/guest`) remains broken and out of scope. See [CHANGELOG.md](CHANGELOG.md) 2026-07-24 entry for full detail.

## Profile
- **Backend**: Implemented — view/update profile (name, email), change password.
- **Flutter**: Profile tab shows placeholder name/avatar; all menu items (Edit Profile, Change Password, Change Language, About) are `print()` stubs with no real screens.
- **API**: `GET/PUT /api/auth/profile`, `POST /api/auth/change-password`.
- **Testing**: None.
- **Status**: **Backend only.** Blocked on Authentication (Milestone 2); tracked as Milestone 8.

## Provinces
- **Backend**: Implemented — list (⚠ unpaginated), detail (with places ordered by rating + offers), create/update/delete.
- **Flutter**: No province browsing UI exists at all — no list screen, no detail screen. Province data only appears nested inside the Offers feed's place data.
- **API**: `GET /api/provinces`, `GET /api/provinces/{id}`, `POST/PUT/DELETE /api/provinces` (auth required for writes).
- **Testing**: None.
- **Status**: **Backend only.** Province detail screen tracked as part of Milestone 7. Note: `GET /api/provinces` and `/{id}` are already public, consistent with the Guest Mode rule that browsing provinces requires no login.

## Places
- **Backend**: Implemented — list with filters (province_id, type, min_rating), paginated; detail (with province, ratings+users, offers); create (multi-image)/update/delete.
- **Flutter**: No dedicated place browsing or detail screen. Place data only surfaces nested inside offer cards on the Home tab.
- **API**: `GET /api/places` (public), `GET /api/places/{id}` (auth-required — inconsistent with index being public), `POST/PUT/DELETE /api/places`.
- **Testing**: None.
- **Status**: **Backend only.** Place detail screen tracked in Milestone 7 (also needs new lat/long columns for map integration). Note: per the new Guest Mode business rule, `GET /api/places/{id}` currently **incorrectly** requires `auth:sanctum` and must become public (Milestone 3); `min_price`/`max_price` must be masked for unauthenticated requests once that's fixed.

## Offers
- **Backend**: List (`GET /api/offers`) is implemented, routed, and correct. Create/show/update/delete are implemented in `OfferController` but **confirmed via API Audit (2026-07-14) to have zero routes** — not "not yet routed" as previously hedged, but definitively unreachable via the API today. Offer management currently only happens through the Admin dashboard. See [API_AUDIT.md](API_AUDIT.md) §2 and Known Bugs #20.
- **Flutter**: **Fully working** — the only complete end-to-end feature in the app. `HomePageBloc` fetches `GET /api/offers` and renders them on the Home tab.
- **API**: `GET /api/offers` (list, routed and used), `POST /api/offers` (routed), `GET/PUT/DELETE /api/offers/{id}` (implemented, **not routed** — needs adding before an offer-detail screen can use them).
- **Testing**: None.
- **Status**: **Complete** (list + display), but **needs rework under Milestone 3**: per the new Guest Mode business rule, the Home tab currently shows every offer's price unconditionally to every user (there being no real guest/authenticated distinction in the app yet). Once real auth exists (Milestone 2) and price masking is enforced (Milestone 3), this screen must switch to showing "Sign In to View Price" for unauthenticated users. Detail view and admin write flows are separate, already-working scope (admin dashboard covers writes).

## Favorites
- **Backend**: Implemented — list (custom pagination shape, not the standard envelope), add, remove, check, toggle. `check`/`toggle` implemented but not routed.
- **Flutter**: Favorites tab is a static placeholder ("You need to add favorite") with no data model, no bloc, no API calls.
- **API**: `GET/POST/DELETE /api/favorites` (routed), `GET /api/favorites/check/{placeId}`, `POST /api/favorites/toggle/{placeId}` (implemented, not routed).
- **Testing**: None.
- **Status**: **Backend only.** Tracked as Milestone 4. Favoriting remains fully login-required for guests (not a browsing action) per the Guest Mode rule, reached via the sign-in-then-resume pattern.

## Ratings
- **Backend**: Implemented — upsert (create/update), `userRatings`, `placeRatings` list endpoints. `DELETE /api/ratings/{id}` was broken (missing `$request` parameter) and was **fixed 2026-07-14 as part of Milestone 1** — see [CHANGELOG.md](CHANGELOG.md).
- **Flutter**: No rating UI anywhere in the app.
- **API**: `POST/PUT/DELETE /api/ratings/{id}` (all working), rating list endpoints (exact routed paths need confirming — see [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §9).
- **Testing**: None automated. Manually verified 2026-07-14: route registration intact (`php artisan route:list`), controller passes `php -l` syntax check, existing test suite still passes. No automated regression test added yet — real Feature test coverage for this endpoint remains tracked under Milestone 13.
- **Status**: **Backend only** (delete bug fixed; feature still has no Flutter UI). Flutter build-out tracked as Milestone 5. Note: per the Guest Mode rule, **viewing** ratings is browsing (no login needed); only **submitting** a rating is restricted — this distinction must be preserved when the Flutter UI is built.

## Search
- **Backend**: Implemented — `SearchController@index` (keyword/type/province/rating/price filters + sort). `searchProvinces`, `searchOffers`, `topRatedPlaces`, `popularProvinces` implemented but not routed.
- **Flutter**: Search tab is a static placeholder; the search button has no handler.
- **API**: `GET /api/search` (routed), four additional search variants implemented but not routed.
- **Testing**: None.
- **Status**: **Backend only.** Tracked as Milestone 6. Note: per the new Guest Mode business rule, `GET /api/search` currently **incorrectly** requires `auth:sanctum` and must become public (Milestone 3) — Smart Search is core browsing functionality, not a personal feature.

## Notifications
- **Backend**: Not implemented — no notification model, table, or endpoints exist anywhere in the codebase.
- **Flutter**: Not implemented — no push notification setup (no FCM/APNs integration in `pubspec.yaml`), no in-app notification UI.
- **API**: None exist.
- **Testing**: N/A.
- **Status**: **Not started.** Not yet in [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) — needs a scoping/requirements discussion (push vs. in-app, what events trigger a notification — e.g. new offer in a favorited place's province?) before it can be planned as a milestone. Flag to product/user before adding.

## Admin Dashboard
- **Backend**: Implemented — session auth with `role=admin` gate, dashboard stats, full CRUD for Provinces/Places/Offers, read+role-edit for Users, read-only Ratings view.
- **Frontend** (Blade, server-rendered — no separate SPA): Implemented and functional for the CRUD flows listed above. Not covered by the `SanitizeInput` middleware that protects the API (input sanitization gap — see [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md) §13).
- **Testing**: None.
- **Status**: **Complete** for its current scope (content management). No user-delete or rating moderation exists by design-so-far — confirm with product if that's intentionally out of scope or a gap.

## Production Deployment Readiness (Render + Neon PostgreSQL)
- **Phase 1 (Audit)**: Complete 2026-07-14 — see [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md). Found 2 deployment blockers and several configuration-only items.
- **Phase 2 (Preparation)**: Complete 2026-07-24 — see [PRODUCTION_PREPARATION_REPORT.md](PRODUCTION_PREPARATION_REPORT.md). Both deployment blockers resolved: the duplicate `sessions` table migration was removed (verified with a real fresh-database migration run), and the `public` storage disk was made provider-agnostic via environment variables (defaults to local disk, unchanged current behavior; switchable to any S3-compatible provider — AWS S3, Cloudflare R2, DigitalOcean Spaces, MinIO, Backblaze B2 — with zero application code changes at switch-time). PostgreSQL is now a fully supported `DB_CONNECTION` option alongside MySQL/MariaDB, which remain the local dev default.
- **Phase 3 (Production configuration)**: Complete 2026-07-24 — see [CHANGELOG.md](CHANGELOG.md). Added explicit `config/cors.php` (previously absent), documented `SESSION_SECURE_COOKIE`/`LOG_CHANNEL=stderr`/`CORS_ALLOWED_ORIGINS` in `.env.example`, fixed a `.gitignore` gap in `massar_backend/` (compiled Blade view cache was not excluded). [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) written as the step-by-step runbook.
- **Repository structure**: a `massar_backend`-only git repository was briefly created, then **removed at the project owner's explicit request 2026-07-24** in favor of a single repository for the whole workspace (`massar/` + `massar_backend/` together) — it had no remotes and was never pushed anywhere. A workspace-root `.gitignore` (`massar_workspace/.gitignore`) is now prepared in advance, specifically to keep the `backups/` folder (contains an old `.env` snapshot with a real local DB password) out of the eventual first commit. [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) and [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md) were updated to match. **No commit has been made anywhere yet.**
- **Actual deployment (GitHub push, Render service, Neon database)**: **Not done, and explicitly paused.** The project owner is creating the GitHub repository; per their instruction, work waits until that exists. See [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md) for the full factual state — this environment also has no `gh`/`render`/`neonctl` CLI or API credentials for those three platforms, so even once the repo exists, provisioning Render/Neon needs either the project owner's direct action or API tokens handed to the assistant.
- **Status**: **Code/config fully prepared; not deployed; waiting for the project owner to create the GitHub repository before proceeding.** There is no production API URL and no admin URL yet.

---

## Known Bugs

| # | Bug | Location | Severity | Status |
|---|---|---|---|---|
| 1 | ~~`RatingController::destroy()` missing `$request` parameter — crashes on every call~~ | `massar_backend/app/Http/Controllers/Api/RatingController.php` | Critical | **Fixed 2026-07-14** (Milestone 1) — see [CHANGELOG.md](CHANGELOG.md) |
| 2 | Duplicate route declarations for provinces/places list endpoints | `massar_backend/routes/api.php` | Medium | Open — tracked Milestone 9 |
| 3 | `ProvinceController@index` has no pagination — loads entire table | `massar_backend/app/Http/Controllers/Api/ProvinceController.php` | Medium | Open — tracked Milestone 9 |
| 4 | Offer province/place exclusivity only enforced in validation, not DB | `massar_backend/database/migrations` (offers table) | Low-Medium | Open — tracked Milestone 9 |
| 5 | ~~Flutter login never calls the API — mock local-only session~~ | `massar/lib/app/presentation/login_screen/` | Critical | **Fixed 2026-07-24** (Milestone 2) |
| 6 | ~~Flutter logout leaves stale token in secure storage~~ | `massar/lib/app/core/secure_storage/secure_storage.dart` | Medium | **Fixed 2026-07-24** (Milestone 2) — `logout()` now clears token, cached user, and login flag together |
| 7 | ~~`SplashScreen` ignores `IsLoggedIn`/`IsNotLoggedIn` distinction, always routes to `/home`~~ | `massar/lib/app/presentation/splash_screen/` | Medium | **Fixed 2026-07-24** (Milestone 2) |
| 8 | ~~`DioService.put()`/`.delete()` have no `requiresAuth` support~~ | `massar/lib/app/core/network/dio_service.dart` | High | **Fixed 2026-07-24** (Milestone 2) |
| 9 | Bearer tokens and full request/response bodies printed via `print()` | `massar/lib/app/core/di.dart`, `dio_service.dart` | Security | Open — not fixed in Milestone 2 (out of approved file/scope list; `print()` calls were reused as-is, not expanded); needs its own milestone |
| 10 | `APP_DEBUG=true` in local `.env` | `massar_backend/.env` | High (security) | **Fixed 2026-07-14** — set to `false` (Milestone 1). Correction to original analysis: this workspace has no git repository anywhere, so `.env` was never actually "committed" as originally worded — the real DB credential in it is still unrotated (see Technical Debt / manual follow-ups below) |
| 11 | `diagnostic.php` unauthenticated diagnostic script | `massar_backend/diagnostic.php` | High (security), though correction: the file lived at the project root, not inside `public/`, so it was only web-reachable if the server were misconfigured to serve the whole repo instead of just `public/` | **Removed 2026-07-14** (Milestone 1, backed up) — see [CHANGELOG.md](CHANGELOG.md) |
| 12 | Google Maps API key hardcoded in `AndroidManifest.xml`, exposed | `massar/android/app/src/main/AndroidManifest.xml` | High (security) | Open — not yet scheduled, needs a milestone |
| 13 | Release build points to hardcoded plaintext-HTTP LAN IP | `massar/lib/app/core/network/local_host.dart` | High (security) | Open — not yet scheduled, needs a milestone |
| 14 | `GET /api/places/{id}` requires `auth:sanctum`, violating the Guest Mode business rule that place detail must be browsable without login | `massar_backend/routes/api.php`, `PlaceController@show` | High (business-rule violation) | Open — tracked Milestone 3 |
| 15 | `GET /api/search` (and variants) require `auth:sanctum`, violating the Guest Mode business rule that Smart Search must be usable without login | `massar_backend/routes/api.php`, `SearchController` | High (business-rule violation) | Open — tracked Milestone 3 |
| 16 | No price masking exists anywhere — every price-bearing response currently exposes `min_price`/`max_price`/`price` regardless of auth state | `massar_backend` (Place/Offer response paths) | High (business-rule violation, latent until real auth exists) | Open — tracked Milestone 3 |
| 17 | Seeded admin credentials (`admin@syria-tourism.com` / `admin123`) and the real local MySQL password in `.env` are unrotated | `massar_backend/database/seeders/AdminSeeder.php`, `massar_backend/.env` | Critical, but operational rather than a code defect | **Deliberately not auto-fixed in Milestone 1** — see [CHANGELOG.md](CHANGELOG.md) "Deferred / Manual Follow-Up" for why this requires coordinated action outside a file edit |
| 18 | `POST /api/auth/guest` throws a database error on every call — queries/writes a `device_id` column that doesn't exist on `users` | `massar_backend/app/Http/Controllers/Api/AuthController.php` (`guestLogin`) | Critical | Open — found during API Audit 2026-07-14. Open product question (not yet resolved) about whether this feature is even needed under the confirmed Guest Mode rule; see [API_AUDIT.md](API_AUDIT.md) §4. Not included in Milestone 2 scope until resolved. |
| 19 | `GET /api/provinces/{id}` requires auth in practice despite an apparently-public route existing — a duplicate `auth:sanctum` route (via `apiResource`) is registered first and wins | `massar_backend/routes/api.php` | High (business-rule violation, same class as #14/#15) | Open — found during API Audit 2026-07-14, verified live. Recommend folding into Milestone 3 rather than waiting for Milestone 9. See [API_AUDIT.md](API_AUDIT.md) §0.1 and §3. |
| 20 | No API route exists to create, view individually, update, or delete an Offer — only `GET /api/offers` (list) is routed | `massar_backend/routes/api.php` | Medium — blocks any future non-Admin offer management, currently harmless since only Admin manages offers | Open — found during API Audit 2026-07-14. Needs a decision: route (with an admin-role check added) or delete the four unreachable controller methods as dead code. See [API_AUDIT.md](API_AUDIT.md) §2. |
| 21 | `GET /api/places` (list) and `GET /api/places/{id}` (detail) return differently-shaped JSON for the same resource — `index()` skips `PlaceResource` entirely | `massar_backend/app/Http/Controllers/Api/PlaceController.php` | Medium, but directly relevant to Milestone 3's price-masking design | Open — found during API Audit 2026-07-14. See [API_AUDIT.md](API_AUDIT.md) §0.4. |
| 22 | ~~`sessions` table created by two separate migrations — `php artisan migrate` fails on a fresh database~~ | `massar_backend/database/migrations/2026_03_22_231253_create_sessions_table.php` | Critical (deployment blocker) | **Fixed 2026-07-24** (Production Prep Phase 2) — redundant migration removed; verified with a real fresh-database `migrate:fresh` run. See [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md) §6 and [CHANGELOG.md](CHANGELOG.md). |
| 23 | ~~Uploaded images use local disk storage only — lost on every Render restart (ephemeral filesystem)~~ | `massar_backend/config/filesystems.php` | Critical (deployment blocker) | **Fixed 2026-07-24** (Production Prep Phase 2) — `public` disk driver is now environment-selectable (local by default, unchanged; any S3-compatible provider via env vars). Actually provisioning and switching to a bucket is Phase 4/5, not yet done. See [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md) §2 and [CHANGELOG.md](CHANGELOG.md). |

## Technical Debt

- Dedicated `Http/Requests` Form Request classes exist on the backend but are unused (both API and Admin controllers validate inline instead) — dead code / duplicated validation logic.
- Two response envelope shapes coexist (`ApiResponse` trait vs. bespoke shapes in `FavoriteController@index`/`SearchController@index`).
- Admin and API controllers duplicate CRUD logic for Province/Place/Offer with subtly different validation rules.
- No automated test coverage anywhere in the stack beyond stub files.
- No localization framework despite bilingual strings already present.
- No structured logging on the Flutter side (`print()` used throughout).
- `NetworkInfo`/connectivity checking is registered in DI but never consulted by any screen.
- Several fully-implemented backend controller methods have no route (search variants, favorite check/toggle, offer show/update/destroy) — either finish wiring them or remove the dead code.

## Next Priority

**Milestones 1 and 2 are complete** (2026-07-14 and 2026-07-24), and **Production Prep Phases 1–3 are complete** (2026-07-24 — see [CHANGELOG.md](CHANGELOG.md), [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md), [PRODUCTION_PREPARATION_REPORT.md](PRODUCTION_PREPARATION_REPORT.md)). All code/config readiness work is done, both deployment blockers are resolved, and a local git repository is ready to push. **Actual deployment has not happened** — see [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md): this environment has no GitHub/Render/Neon CLI or API access, so pushing the repo, provisioning Render, and provisioning Neon all require the project owner's direct action (or API tokens handed to the assistant), per [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md). **Milestone 3 — Guest Mode Access & Price Visibility Enforcement** remains the next *feature* roadmap item once deployment concludes.

Outstanding operational (non-code) items, still relevant for deployment: rotating/replacing the seeded admin credentials before production use, and provisioning fresh, non-reused database credentials for the Neon instance rather than carrying over the local MySQL password.

---

*Update this file immediately after completing any task from [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md), per [AI_RULES.md](AI_RULES.md).*
