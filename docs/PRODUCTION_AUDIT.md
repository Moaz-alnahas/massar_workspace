# Massar Backend — Production Deployment Audit

> **Phase 1 of the Render/Neon deployment effort. Read-only — no code was modified to produce this document.**
> Target: Laravel backend on **Render** (web service), database on **Neon PostgreSQL** (free tier), consumed by the Flutter app over HTTPS.
> Audited 2026-07-24 against the current state of `massar_backend/` (post–Milestone 1 and Milestone 2; no backend code changed in either of those milestones beyond `RatingController::destroy()`, `.env`'s `APP_DEBUG`, and removing `diagnostic.php`).

---

## Executive Summary

The backend's application code is in good shape for this migration — it already uses Laravel's `url()`/`Storage` helpers instead of hardcoded hosts, already ships a working `pgsql` connection definition, and has no queued jobs or Redis dependency to worry about. The real risks are **infrastructure-shaped, not code-shaped**: a migration that cannot run on a fresh database, and a storage strategy that will silently lose every uploaded image the first time Render restarts the service. Neither requires rewriting anything — both have small, targeted fixes that reuse the existing architecture. Nothing found here requires a rewrite, an architecture change, or a broken API contract.

**Deployment blockers found: 2 (both fixable without breaking anything). Security items to close before going live: 4. Everything else is configuration.**

---

## 1. Environment Configuration

**Current state**: One `.env` (local dev, `APP_ENV=local`, `APP_DEBUG=false` as of Milestone 1) and one `.env.example` (safe template, `sqlite` default, no secrets). Every config file reviewed (`app.php`, `database.php`, `filesystems.php`, `sanctum.php`, `session.php`, `logging.php`, `cache.php`, `queue.php`) is fully `env()`-driven — **no hardcoded hosts, ports, or credentials found anywhere in `config/`**.

**What's already production-ready**: the env-driven pattern itself. Nothing needs to change structurally here — Render's environment variables dashboard is a drop-in replacement for `.env`.

**What must be changed for Render**:
- `APP_ENV=production`
- `APP_DEBUG=false` (already the case locally as of Milestone 1 — must be carried into Render's env vars, not left to default)
- `APP_URL` must be set to the actual Render service URL (e.g. `https://massar-backend.onrender.com`) — see §4 APP_URL Usage below for why this matters beyond cosmetics.
- `APP_KEY` — generate a **new** key for production via `php artisan key:generate --show` and set it as a Render env var. Do not reuse the local dev key (`base64:l4xn5T...` currently in `.env`) — deployments should each have their own key.
- Database vars (`DB_CONNECTION=pgsql`, `DB_HOST`, `DB_PORT=5432`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`) — Neon provides all of these as a connection string; needs to be split into individual vars or Neon's `DB_URL` can be used directly since `config/database.php`'s `pgsql` connection already supports a `url` key via `env('DB_URL')`.

**Risk**: none of this is code risk — it's a checklist of values to set correctly once in Render's dashboard. The risk is purely "forgetting one," which Phase 3 will turn into an explicit checklist.

---

## 2. Storage Configuration & Uploaded Images — ⚠️ DEPLOYMENT BLOCKER

**Current state**: `config/filesystems.php`'s `public` disk uses the `local` driver, writing to `storage/app/public/`, symlinked to `public/storage`. Every image-handling controller (`Admin\ProvinceController`, `Admin\PlaceController`, `Admin\OfferController`) consistently calls `Storage::disk('public')` for both writes and deletes — clean, consistent, no hardcoded paths anywhere (verified via grep across `app/`). Image URLs are generated via Laravel's global `url('storage/' . $path)` helper in every API Resource (`UserResource`, `OfferResource`, `ProvinceResource`, `PlaceResource`) — **no hardcoded `localhost`/IP anywhere in `app/`** (verified by grep; zero matches).

**The blocker**: Render's standard web services have an **ephemeral filesystem**. Anything written to local disk — including everything in `storage/app/public` — is wiped on every deploy and on every restart (auto-restart after a crash, scaling event, or the free tier's spin-down/spin-up cycle). Every image uploaded through the admin dashboard would work immediately after upload and then **silently disappear** the next time the service restarts. This is not a hypothetical edge case on a free-tier deployment — restarts happen routinely.

**Why this isn't a code problem**: the existing code already funnels every image operation through `Storage::disk('public')` — a single seam, not eleven scattered ones. Laravel ships an `s3` disk definition in this exact `filesystems.php` already (unused today, `AWS_*` env vars already present but blank in `.env.example`). The fix is **entirely configuration**: repoint the `public` disk's driver to `s3` (or an S3-compatible provider — Cloudflare R2 and Backblaze B2 both work with Laravel's S3 driver and have free tiers) via env vars, with zero changes to any controller, because they already only ever say `Storage::disk('public')`, never `Storage::disk('local')` directly. This is the single most important recommendation in this audit.

**What must be changed**: provision an S3-compatible bucket, set `FILESYSTEM_DISK` or the `public` disk's driver accordingly, add `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY`/`AWS_DEFAULT_REGION`/`AWS_BUCKET`/`AWS_URL` (or the R2/B2 equivalents) to Render's env vars. This is Phase 2/5 work, not done in this audit.

**`artisan storage:link`**: still required in this new setup too, for any *local* fallback/dev use, but production traffic would be served directly from the S3-compatible bucket's URL once reconfigured (via the `url` key already present in the `s3` disk config) — so the symlink stops being the thing serving production images, but doesn't need to be removed either.

---

## 3. APP_URL Usage

Already covered in part above. Confirmed via grep: **zero hardcoded URLs anywhere in `app/`** — every URL-generating call site (`UserResource`, `OfferResource`, `ProvinceResource`, `PlaceResource`) uses the `url()` global helper, which derives from `config('app.url')` (i.e. `APP_URL`). This is exactly the pattern needed for Render — setting `APP_URL` correctly in the environment is sufficient; no code changes needed here.

**One nuance worth testing after deploy**: Render (like most PaaS platforms) terminates TLS at a proxy in front of the app container, forwarding plain HTTP internally with `X-Forwarded-*` headers. Laravel needs to trust that proxy (via `TrustProxies` configuration) or `url()`/`route()` can generate `http://` links instead of `https://` even when `APP_URL` is set correctly, and Laravel's CSRF/session-secure-cookie logic can misbehave. **This project's `bootstrap/app.php` does not currently configure `trustProxies`** — worth adding in Phase 2, low-risk, standard Laravel PaaS boilerplate.

---

## 4. CORS

**Finding**: **no `config/cors.php` file exists in this project** (confirmed via directory listing — `config/` contains `app.php, auth.php, cache.php, database.php, filament.php, filesystems.php, logging.php, mail.php, queue.php, sanctum.php, services.php, session.php`, no `cors.php`). Laravel 11+ normally ships this file in a fresh install; its absence here means CORS behavior is currently whatever the framework's internal un-published defaults resolve to, which is not something this audit should guess at without testing.

**Why it may not matter today**: the Flutter mobile app talks to the API directly over HTTP(S) using Dio — mobile HTTP clients are not subject to browser CORS restrictions at all. CORS only matters for browser-based consumers: the admin dashboard (same-origin, not cross-origin, so unaffected) and any future web build of the Flutter app or third-party browser-based API consumer.

**Recommendation**: publish an explicit `config/cors.php` before going live, even if permissive, so behavior is defined rather than inherited from framework defaults — cheap insurance, and needed the moment a web Flutter build or any browser-based admin API usage is added. Not a hard blocker for the current mobile-only client.

---

## 5. Sanctum Configuration & Authentication

**Current state**: `config/sanctum.php` is untouched from Laravel's default — `stateful` domains default list, `guard => ['web']`, standard middleware. The app uses Sanctum in **token mode** (`personal_access_tokens`, bearer tokens via `Authorization: Bearer <token>`), not the cookie-based SPA mode. This matters because most Sanctum-in-production gotchas (stateful domains, `SANCTUM_STATEFUL_DOMAINS`, CORS-with-credentials) are **specific to the cookie-based SPA flow**, which this app does not use for its mobile client. Token-mode Sanctum has no meaningful Render-specific configuration burden beyond the app being reachable over HTTPS.

**Admin dashboard auth** is separate: Laravel's session guard (`web`), `SESSION_DRIVER=database` (already Postgres-compatible — the `sessions` table just needs to exist, see §8 below). One item to set explicitly for production: **`SESSION_SECURE_COOKIE`** is currently unset in `.env` (defaults to `null`/inferred). Since Render always serves HTTPS at the edge, this should be explicitly set to `true` in production so the admin session cookie is never sent over a downgraded connection.

**No code changes needed for Sanctum itself.**

---

## 6. Database Configuration

**PostgreSQL readiness**: `config/database.php` **already contains a complete, correctly-structured `pgsql` connection definition** (host, port 5432, database, username, password, `sslmode`, `search_path`) — this ships with Laravel by default and has not been removed or altered in this project. Switching `DB_CONNECTION` from `mysql` to `pgsql` and supplying Neon's credentials is, on the config side, a pure environment-variable change. **MySQL compatibility is unaffected** — the `mysql`/`mariadb` connection blocks are untouched, so local development can keep using MySQL exactly as today; only the deployed environment's `DB_CONNECTION` differs.

**Migration compatibility, checked column-by-column across all 11 migration files**:
- `$table->enum('type', ['restaurant', 'hotel'])` (places) — Laravel's schema grammar translates `enum()` to a `CHECK` constraint on PostgreSQL automatically (Postgres has no native inline enum). **No change needed**, this is standard Laravel cross-database abstraction, already correct.
- `$table->json('images')` (places) — PostgreSQL has native `JSON`/`JSONB` support; Laravel's `json()` maps directly. **No change needed.**
- `$table->string('name')->unique()->change()` (users) — column modification via `->change()` is natively supported by Laravel 11+ without requiring `doctrine/dbal` (confirmed not a `composer.json` dependency, consistent with this being Laravel 13). **No change needed.**
- `decimal`, `foreignId`, `tinyInteger`, `timestamps`, `unique([...])` — all standard, cross-database-compatible Laravel schema methods used correctly throughout. **No change needed.**

**⚠️ DEPLOYMENT BLOCKER — the `sessions` table is created by two separate migrations**:
1. `0001_01_01_000000_create_users_table.php` (lines 30–37) creates `users`, `password_reset_tokens`, **and `sessions`** all in one migration.
2. `2026_03_22_231253_create_sessions_table.php` **creates `sessions` again**, with an almost-identical (not quite identical — `payload` is `longText` in the first, plain `text` in the second) schema.

Migrations run in filename/timestamp order, so on a **fresh database** (exactly what a new Neon project is), the second migration will attempt `CREATE TABLE sessions` on a table that already exists from the first — `php artisan migrate` will **fail outright** partway through, on both MySQL and PostgreSQL equally (this is not Postgres-specific; it would fail identically against a fresh MySQL database too, which is presumably why the local dev database — set up incrementally over time, never truly "fresh-migrated" in one pass — never surfaced this). This must be fixed before the first production migration runs; the fix (delete or neutralize the redundant migration) is small and doesn't touch any other schema, model, or API behavior. **Not fixed in this audit — Phase 1 is read-only; flagged here for Phase 4.**

**UTF-8 / Arabic content**: MySQL config uses `utf8mb4`/`utf8mb4_unicode_ci` explicitly. PostgreSQL's `pgsql` connection block uses `charset => utf8` (Postgres's `UTF8` encoding, which — unlike MySQL's plain `utf8` — is already full 4-byte UTF-8, so this is correct as-is and needs no `utf8mb4`-style workaround; Postgres doesn't have the historical 3-byte-vs-4-byte utf8 split MySQL has). Arabic strings (already present in seeded offer/place data, e.g. "عرض 50%") will store and round-trip correctly on Neon with no config change. **No change needed.**

**Foreign keys & indexes**: every foreign key across `places`, `ratings`, `favorites`, `offers` uses `foreignId(...)->constrained()->onDelete('cascade')`, which Laravel translates correctly on Postgres, and automatically indexes the FK column. The two composite-unique constraints (`ratings`: `[user_id, place_id]`, `favorites`: `[user_id, place_id]`) are standard `unique()` calls, fully portable. **No change needed.**

---

## 7. Queue Configuration

**Current**: `QUEUE_CONNECTION=database` in `.env`. **Confirmed via grep: nothing in `app/` uses `ShouldQueue`, `Queue::`, or `dispatch()` anywhere** — no jobs, no listeners, no notifications are actually queued today. The `jobs` table exists (from the default Laravel skeleton migration) but nothing writes to it.

**Recommendation**: since nothing is queued, `QUEUE_CONNECTION=sync` is simpler and avoids needing a separate worker process/dyno on Render (which the free tier doesn't cheaply support anyway) — `database` driver would work too if ever needed, but there's no current reason to run a queue worker at all. Low priority, purely a simplification, not a blocker.

---

## 8. Cache Configuration

**Current**: `CACHE_STORE=database` in `.env`, using the `cache` table (already in migrations, already Postgres-compatible per §6). This is a reasonable choice for Render specifically **because** Render's filesystem is ephemeral — a `file`-driver cache would be wiped on every restart anyway, so `database` (or `array`, which is per-process/in-memory and also restart-safe by virtue of not persisting anything) are the two sensible options here. **No change needed** — the current choice is actually well-suited to the target platform, whether or not that was deliberate.

---

## 9. Logging

**Current**: `LOG_CHANNEL=stack` → `LOG_STACK=single` → writes to `storage/logs/laravel.log`, a file on local disk.

**Issue**: same root cause as §2 — Render's ephemeral filesystem means this log file disappears on every restart and, more importantly, **is not visible anywhere in Render's dashboard**, which surfaces `stdout`/`stderr` from the running process, not arbitrary files on disk. Effectively, production errors would be logged to a place no one can see.

**Fix (config-only, already available)**: `config/logging.php` already defines a `stderr` channel (`StreamHandler` → `php://stderr`) — this ships with Laravel by default and is already present in this project unmodified. Setting `LOG_CHANNEL=stderr` (or `stack` with `LOG_STACK=stderr`) via Render's env vars is sufficient; no code change needed, the channel definition already exists and is correctly configured to read its level from `LOG_LEVEL`.

---

## 10. File Permissions

Not independently testable from a Windows development machine ahead of actual deployment, but no red flags in the code: no `chmod`/`chown` calls anywywhere in `app/`, standard Laravel `storage/` and `bootstrap/cache/` writable-directory requirements apply as they would to any Laravel app on Render's PHP runtime. Worth a smoke check after first deploy (confirm `storage/logs`, `storage/framework/*`, `bootstrap/cache` are writable by the runtime user), but nothing in this codebase does anything unusual with permissions.

---

## 11. Route Caching Compatibility — ⚠️ needs a decision

**Finding**: `routes/web.php` defines **four Closure-based routes** — `GET /` (returns the welcome view), `GET /login`, `POST /login`, and `POST /logout` — all as inline closures rather than controller methods (the admin CRUD routes further down correctly use `Route::resource(...)` with real controllers, and all of `routes/api.php` uses controller references — this issue is isolated to these four web routes).

**Why it matters**: `php artisan route:cache` — a common Laravel production-optimization step, sometimes included by default in PaaS build scripts — **fails outright** on any route using a Closure (`LogicException: Unable to prepare route for serialization. Uses Closure.`). If a Render build/start command runs `route:cache` without knowing about this, the deploy will fail at that step.

**Two valid paths, either is fine — not decided in this audit**:
1. **Don't run `route:cache`** in the Render build command. The app works correctly without it; route resolution is marginally slower per-request but for an app this size the difference is not meaningful. Zero code changes.
2. **Convert the four closures to controller methods** (e.g. a small `Auth\LoginController` or adding methods to an existing controller) so `route:cache` becomes usable. Small, mechanical, low-risk change — but it is a code change to routing behavior, so per the standing project rules it should go through the same "explain the plan, list the files, wait for approval" process as any other code change, not be done inside this read-only audit.

This audit recommends option 1 for now (simplest, zero risk, no behavior change) and treats option 2 as an optional future optimization.

---

## 12. Config Caching Compatibility

**Finding**: no closures, no runtime-only values (like unresolvable service container bindings) found in any `config/*.php` file — every value reviewed resolves through `env()` calls, which is exactly what `config:cache` expects (it's the *live* reading of `$_ENV` inside controllers/services via `env()` directly, bypassing `config()`, that breaks under config caching — and no such direct `env()` calls were found outside the `config/` files themselves during this audit's review of `app/`). **`php artisan config:cache` should work without issue**, unlike `route:cache`.

---

## 13. Production Readiness — Summary Table

| Area | Status | Action needed |
|---|---|---|
| Environment config pattern | ✅ Ready | Set correct values in Render dashboard (Phase 3) |
| Storage / uploaded images | 🔴 **Blocker** | Move `public` disk to S3-compatible storage (Phase 2/5) |
| APP_URL usage in code | ✅ Ready | None — already fully env-driven |
| Reverse-proxy / HTTPS trust | ⚠️ Needs config | Add `trustProxies` in `bootstrap/app.php` (Phase 2) |
| CORS | ⚠️ Undefined | Publish explicit `config/cors.php` before any browser-based consumer exists |
| Sanctum | ✅ Ready | Token-mode auth has no Render-specific burden |
| Session cookie security | ⚠️ Needs config | Set `SESSION_SECURE_COOKIE=true` in production env |
| Database (Postgres compatibility) | ✅ Ready, except one migration | Fix duplicate `sessions` table migration (Phase 4) — **blocker** |
| UTF-8 / Arabic content | ✅ Ready | No change needed |
| Queue | ✅ Ready | Recommend `sync` (nothing is actually queued) |
| Cache | ✅ Ready | `database` driver already well-suited to ephemeral hosting |
| Logging | 🔴 **Invisible in prod** | Switch to `stderr` channel (config-only, channel already defined) |
| File permissions | ✅ Likely fine | Smoke-test after first deploy |
| Route caching | ⚠️ Needs a decision | Skip `route:cache`, or refactor 4 closures (optional, separate approval) |
| Config caching | ✅ Ready | No blockers found |

---

## Security Issues Found (beyond what Milestone 1 already addressed)

1. **`SanitizeInput` middleware mutates `password` fields** via `strip_tags()`/`htmlspecialchars()` before they're hashed on register and compared on login — self-consistent (both sides see the same transform) but means the *actual* stored credential is a mutated version of what the user typed, and it will silently corrupt any legitimate account content (place names, descriptions) containing `&`, `<`, `>`, `'`, `"`. Not new to this audit (previously flagged in [API_AUDIT.md](API_AUDIT.md)), re-flagged here because production content (real place/offer data, not just seed data) makes this a live data-integrity risk, not just a theoretical one.
2. **No explicit `SESSION_SECURE_COOKIE`** — should be `true` in production so the admin session cookie is HTTPS-only.
3. **No explicit `config/cors.php`** — undefined is not the same as intentionally configured; should be published and reviewed before any browser-based client exists.
4. **`APP_KEY` must be regenerated for production**, not copied from the local `.env` — reusing a dev key in production is a real (if commonly overlooked) risk, since anyone with the dev key could decrypt production-encrypted values (session data, encrypted cookies) if the two environments' keys matched.

No new SQL-injection, mass-assignment, or authorization gaps were found beyond what [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md) and [API_AUDIT.md](API_AUDIT.md) already documented (e.g. the still-open question of whether province/place/offer write endpoints should require an admin role, not just `auth:sanctum` — unrelated to this deployment and unchanged by it).

---

## Deployment Blockers (must fix before first production deploy)

1. **Duplicate `sessions` table migration** — `php artisan migrate` will fail on a fresh Neon database. (§6)
2. **Local-disk image storage** — every uploaded image will be lost on the first Render restart unless storage is moved to S3-compatible object storage before real content is uploaded. (§2)

Everything else in this document is a configuration value to set correctly (Phase 3) or an optional decision (route caching), not a blocker.

---

## What Is Already Production-Ready (no code change needed)

- Environment-driven configuration throughout `config/` — no hardcoded hosts/credentials anywhere.
- `url()`-based image URL generation in every API Resource — zero hardcoded `localhost`/IP references in `app/`.
- A complete, correct PostgreSQL connection definition already present in `config/database.php`.
- Schema design (enum→check constraint, JSON columns, decimals, foreign keys, composite uniques) is fully cross-database portable as written — confirmed migration-by-migration.
- UTF-8/Arabic content handling needs no special configuration for Postgres.
- No queued jobs, no Redis dependency — nothing extra to provision.
- A `stderr` log channel already exists in `config/logging.php`, ready to switch to via env var alone.
- `config:cache` is safe to use as-is.
- Sanctum token-mode auth (the mode this app actually uses) has no Render-specific configuration burden.

---

*Phase 1 complete. No code was modified. See the plan for Phase 2 onward in the accompanying message — implementation requires approval per [AI_RULES.md](AI_RULES.md) before any file is changed.*
