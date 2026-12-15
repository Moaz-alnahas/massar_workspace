# Massar — Production Deployment Plan (Phase 4)

> **Planning document only.** Nothing in this document has been executed. No Render or Neon account has been created, no application code has been modified, and no API has changed as a result of this document. Every action below requires explicit approval before being carried out, per the project owner's instruction. Companion to [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) (the step-by-step how-to) and [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md) (the factual "is it deployed yet" record) — this document is the roadmap that ties them together with explicit approval gates.

---

## 0. Repository Verification (done, read-only)

Verified directly against the actual pushed commit on GitHub (`git fetch origin`, then inspected `origin/main`'s tree — not assumed from the earlier local push attempt):

| Check | Result |
|---|---|
| `origin/main` matches the locally-audited commit | ✅ `6baf04c`, confirmed identical via `git fetch` + `git log` comparison |
| Flutter project present | ✅ `massar/` (182 files) |
| Laravel backend present | ✅ `massar_backend/` (124 files) |
| Docs present | ✅ `docs/` (12 files) |
| `.env` (real file, any project) | ✅ Not present — verified via `git ls-tree -r origin/main --name-only` grep, zero matches |
| `backups/` (contains an old `.env` snapshot with a real DB password) | ✅ Not present — verified same way |
| Credentials/tokens in committed docs | ✅ Checked in the prior session (grepped for the real DB password, the seeded admin password beyond its already-documented default, and realistic bearer-token patterns) — none found beyond the already-flagged, intentionally-documented seed defaults |
| Build artifacts (`vendor/`, `node_modules/`, Flutter `build/`, `.dart_tool/`) | ✅ None present |

**Repository is clean and matches what was intended.** No corrective action needed before proceeding.

---

## 1. Backend Deployment Plan (Render)

**Root Directory**: `massar_backend` — this is the single most important non-default Render setting for this monorepo. Leaving it blank makes Render try to build from the repo root, where there's no `composer.json`/`artisan`, and the build fails immediately.

**Build Command**:
```bash
composer install --no-dev --optimize-autoloader && php artisan config:clear
```
Deliberately **excludes** `php artisan route:cache` — `massar_backend/routes/web.php` has 4 closure-based routes (`/`, `/login` GET+POST, `/logout`) that make route caching fail outright (Laravel cannot serialize a Closure). This was surfaced in [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md) §11 as an optional future refactor, not something to force through now.

**Start Command** (first deploy — see §1.4 Migration Strategy for why migrations are split out below rather than chained here on day one):
```bash
php artisan storage:link && php artisan serve --host=0.0.0.0 --port=$PORT
```

**Required environment variables** (full list, values TBD at actual provisioning time — see [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) Step 4 for the complete table with explanations):

| Variable | Source |
|---|---|
| `APP_NAME`, `APP_ENV=production`, `APP_DEBUG=false` | Fixed values |
| `APP_URL` | Assigned by Render after first deploy, then set and redeployed |
| `APP_KEY` | Generated locally (`php artisan key:generate --show`) — **fresh key, never the local dev key** |
| `DB_CONNECTION=pgsql`, `DB_URL` | From Neon (§2) |
| `SESSION_DRIVER=database`, `SESSION_SECURE_COOKIE=true` | Fixed values (already documented in `.env.example`, not yet activated) |
| `LOG_CHANNEL=stderr` | Fixed value — makes logs visible in Render's dashboard (the channel already exists in `config/logging.php`, unused until this is set) |
| `CACHE_STORE=database`, `QUEUE_CONNECTION=sync` | Fixed values (nothing in this app is actually queued — confirmed by code search in Phase 1 audit) |
| `FILESYSTEM_DISK=local`, `FILESYSTEM_PUBLIC_DRIVER=local` | Starting value — see §1.3 Storage Handling for the upgrade path |
| `CORS_ALLOWED_ORIGINS` | `*` initially |

**Production Laravel configuration** — already done in code (Production Prep Phases 1–3, all previously committed and pushed):
- Portable `sessions` migration (no longer created twice — was a hard fresh-migrate blocker, fixed and verified against a disposable database).
- `trustProxies(at: '*')` in `bootstrap/app.php` for Render's edge proxy.
- Explicit `config/cors.php` (previously absent).
- `config:cache`-safe (no closures/unresolvable values in any config file).

**§1.3 Storage handling for uploaded images**: Render's filesystem is ephemeral — starting with `FILESYSTEM_PUBLIC_DRIVER=local` means uploaded images survive until the next restart/redeploy, then are lost. This is acceptable for initial smoke-testing (no real content yet) but **must be switched to an S3-compatible provider before real admin content is uploaded**. The switch is a pure environment-variable change (`FILESYSTEM_PUBLIC_DRIVER=s3` + credentials/endpoint) — no code change, because Production Prep Phase 2 already made the `public` disk driver-agnostic and fixed the 4 `Http/Resources` classes to ask the disk for its own URL instead of hand-building one. No specific provider is chosen or recommended in this plan — that's an open decision for whoever provisions the bucket, consistent with the "don't lock to a provider" rule from that phase.

**§1.4 Migration strategy**: **Run migrations manually on the first deploy, not automatically on every boot.** Rationale: this is the *first-ever* run of these migrations against a brand-new database engine (PostgreSQL) — even though the fresh-migrate blocker was already fixed and verified against a disposable MySQL database, that verification was not against Postgres specifically (no `pdo_pgsql` driver is available in the current local environment to test with directly — noted as a residual unknown, not glossed over). Steps:
1. Deploy once with the Start Command *not* including a migrate step, so the service exists but the schema doesn't yet.
2. Run `php artisan migrate --force` once via Render's Shell/Job tooling, watching the output directly.
3. Only after confirming success, decide whether to fold `migrate --force` into the Start Command for future deploys (convenient, but reconsider once real production data exists — an unattended migration on every restart is a different risk profile once there's real data to protect).

---

## 2. Database Plan (Neon PostgreSQL)

- **Create** a Neon project (region close to Render's).
- **Map MySQL → PostgreSQL**: no code mapping is required — `massar_backend/config/database.php` already ships a complete, correct `pgsql` connection block (present since the framework's default install, untouched by any of this project's changes). Switching is purely `DB_CONNECTION=pgsql` + Neon's connection string, either as `DB_URL` (simplest) or split into `DB_HOST`/`DB_PORT`/`DB_DATABASE`/`DB_USERNAME`/`DB_PASSWORD`.
- **MySQL compatibility is preserved** — the `mysql`/`mariadb` blocks in the same config file are untouched; local development keeps using MySQL by default. This satisfies the standing project rule (MySQL for local dev, PostgreSQL for production, both via environment variables only, never a code branch).
- **Migration compatibility** — verified by inspection in [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md) §6, migration-by-migration: `enum()` → Postgres `CHECK` constraint (Laravel handles this automatically), `json()` → native Postgres JSON, `decimal`/`foreignId`/composite `unique()` — all standard, portable Laravel schema methods, no MySQL-only syntax found anywhere in the 11 migration files. The one real blocker found (duplicate `sessions` table across two migrations) was already fixed and proven against a disposable database in Production Prep Phase 2.
- **Residual unknown, stated plainly**: the fix above was verified against MySQL (the only PDO driver available in this environment — `pdo_pgsql` is not installed locally), not against a live Postgres instance. The migration syntax is standard/portable and there's no specific reason to expect a Postgres-specific failure, but this has not been proven against real Postgres yet. **Running `migrate --force` against the real Neon database for the first time (§1.4) is exactly where this gets its first real test** — treat any failure there as a new finding, not a regression of something already "verified."
- **Seed initial data**: run `php artisan db:seed --class=AdminSeeder --force` once, then **change the seeded password immediately** through the admin dashboard or directly in the database — `admin@syria-tourism.com` / `admin123` is a known default, already flagged repeatedly in this project's own documentation (Known Bug, tracked since Milestone 1) as unfit for anything beyond local dev.

---

## 3. API Verification Plan (post-deploy)

**No API contract changes are expected or intended.** Nothing in Production Prep Phases 1–3 touched a controller, a route, or a response shape — verified concretely each time (byte-identical `Storage::disk()->url()` vs. the old hand-built URL under current config; `route:list` route count/shape unchanged; live `GET /api/offers` response shape inspected and matched). Deployment itself (new host, new database engine) should not change any contract either, but "should" is not "verified" — the checklist below is how that gets confirmed for real, once there's a live URL to test.

Endpoint-by-endpoint verification checklist (to run once deployed, not before):

| Area | What to verify | Depends on Flutter UI existing? |
|---|---|---|
| **Authentication** | `POST /api/auth/register`, `/login`, `/logout`, `GET/PUT /api/auth/profile` all work over HTTPS; token issuance/revocation correct | No — API-level (curl) verification is sufficient and is what [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) Step 7 already scripts |
| **Guest mode (API level)** | `GET /api/offers`, `/api/provinces`, `/api/places` all succeed with **no** `Authorization` header | No — API-level only |
| **Offers** | `GET /api/offers` returns real data with correctly-formed image URLs (pointing at the deployed host, not `localhost`/a LAN IP) | No — Flutter already consumes this (the one fully-working feature) |
| **Provinces** | `GET /api/provinces`, `/api/provinces/{id}` return expected shape | No Flutter UI exists yet (per [CURRENT_STATUS.md](CURRENT_STATUS.md) — no province browsing screen) — **API-level verification only, this is not something the Flutter app can be used to test today** |
| **Places** | `GET /api/places`, `/api/places/{id}` return expected shape | Same as above — no Flutter place-detail screen exists yet |
| **Favorites** | `GET/POST/DELETE /api/favorites` work correctly against a real token | No Flutter UI exists yet (Favorites tab is still a static placeholder per [CURRENT_STATUS.md](CURRENT_STATUS.md)) — **API-level only** |
| **Ratings** | `POST/PUT/DELETE /api/ratings` work, including the Milestone 1 `destroy()` fix, against real data | No Flutter UI exists yet — **API-level only** |
| **Search** | `GET /api/search` works | No Flutter UI exists yet (Search tab is still a static placeholder) — **API-level only**, and this endpoint currently still incorrectly requires `auth:sanctum` per the still-open Guest Mode gap (Milestone 3, not yet done — see §5 below) |

**This is an important, deliberate distinction to flag**: "test X after deployment" and "test X in the Flutter app after deployment" are two different things for Favorites, Search, Provinces, and Places — those features have no Flutter screen yet regardless of where the backend is hosted. Deployment does not change that; it's tracked separately in [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) Milestones 4–7. The verification plan above only claims what's actually achievable: confirming the *backend* works correctly at each of these endpoints once live, via direct API calls — not confirming a Flutter user-facing flow that doesn't exist yet.

---

## 4. Flutter Integration Plan

**Not executed in this document — planning only, per explicit instruction not to modify code yet.**

**§4.1 Base URL change**: `massar/lib/app/core/network/local_host.dart` currently reads:
```dart
String getBaseUrl() {
  if (kDebugMode) {
    return "http://192.168.1.8:8000";
  }
  return "http://192.168.1.8:8000";
}
```
Both branches currently point at the same local LAN IP (a temporary state from recent local device testing). Once a production URL exists, the planned change is narrowly scoped: the release-mode (`else`) branch changes to the deployed HTTPS URL; the debug-mode branch's fate is a decision for whoever's actively developing at that time (keep pointing at a local/LAN backend for continued local testing, or also point at production — not decided here, flagged as a choice, not assumed). This is a one-line, one-file change with no ripple effects on any other Flutter code, since `getBaseUrl()` is the single seam every network call already goes through (`DioService`/`di.dart`).

**§4.2 Image URL verification**: once deployed, confirm the Flutter app renders images correctly from the new HTTPS host. This should just work — the backend's image URLs are generated via `Storage::disk('public')->url()` (Production Prep Phase 2), which correctly reflects whatever host/disk is actually configured — but "should just work" gets confirmed, not assumed, once there's a real deployed URL to point the app at.

**§4.3 Authentication flow verification**: re-run the same verification already done locally in Milestone 2 (real login, token + user persistence, token attached to authenticated requests, restart-persistence, logout clears everything) — but now against the deployed HTTPS backend instead of a local LAN address. This is largely a *rerun* of already-passing coverage (the `massar/integration_test/auth_flow_test.dart` written for Milestone 2), pointed at a new base URL, not new work.

**§4.4 Guest rules verification — important gap, stated plainly**: the four guest-rule checks requested —
- Guest can browse ✅ — already true today, verified multiple times (offers/provinces/places are public endpoints).
- Guest can add favorites after sign-in — **not yet buildable**: no Favorites UI exists in Flutter yet (Milestone 4, not started).
- **Guest cannot see prices until sign-in — not yet true today, anywhere.** This is the Guest Mode business rule documented in [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3 and [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §10, but its actual enforcement (server-side price masking, plus the "Sign In to View Price" UI) is **Milestone 3 — Guest Mode Access & Price Visibility Enforcement**, which has not been implemented yet. Today, the Offers tab shows every price to everyone, logged in or not. Deploying to Render/Neon does not change this — it's a separate, not-yet-done feature milestone, not a deployment task.
- After sign-in, user resumes the action — the underlying mechanism (`BlocBuilder`-driven reactive screens, confirmed working for the one entry point that exists — `HomePage`'s AppBar login button) is in place from Milestone 2, but there's no *second* restricted action yet to resume into (Favorites/Ratings don't have UI), so this can only be meaningfully verified once Milestone 3/4 exist.

**This plan does not attempt to make the guest price-masking rule true as part of deployment** — that would be a scope-creep code change into Milestone 3 territory, explicitly not authorized by this Phase 4 request ("do not modify application code yet"). It's called out here so "verify guest rules" isn't silently interpreted as already-satisfied when it isn't.

---

## 5. Known Gaps This Plan Does Not Close

Stated explicitly so deployment isn't mistaken for feature completeness:

1. **Guest Mode price-masking (Milestone 3)** is not implemented. Deploying the current codebase to production means the deployed app has the *same* gap the local app has today — prices visible to everyone, `GET /api/places/{id}` and `GET /api/search` still incorrectly require auth (Known Bugs #14/#15 in [CURRENT_STATUS.md](CURRENT_STATUS.md)).
2. **Favorites, Search, Ratings, Place/Province detail screens** have no Flutter UI yet (Milestones 4–7). Their backends can be verified post-deploy at the API level (§3 above); their user-facing flows cannot, because they don't exist yet.
3. **Postgres-specific migration behavior is unverified** until the real `migrate --force` run against Neon (§1.4/§2) — flagged as a real unknown, not assumed safe purely because MySQL verification passed.
4. **Object storage provider is not yet chosen or provisioned** (§1.3) — starting with local disk is fine for initial smoke-testing only.

None of these block *deploying what exists today* — they block calling the deployment "feature-complete" against the full Guest Mode / Milestone 3+ vision. Worth having explicit, not discovered after the fact.

---

## 6. Execution Order & Approval Gates

Proposed sequence, each gated on explicit approval before proceeding to the next (matching the pattern used throughout this project):

1. **Approve this plan** (current step).
2. **Provision Neon** — create the database, obtain the connection string. (External account creation — requires the project owner, per "do not create Render/Neon accounts.")
3. **Provision Render** — create the web service with the Root Directory/build/start commands from §1, set env vars from §1. (Same — external account action.)
4. **First deploy without auto-migration** → **run migrations manually** (§1.4) → confirm success → decide on folding migrations into the Start Command going forward.
5. **Seed admin, rotate the seeded password immediately.**
6. **Run the API verification checklist (§3)** against the live URL.
7. **Only after §6 passes**: change Flutter's `getBaseUrl()` (§4.1) — this is explicitly the Flutter integration step the project owner has separately gated ("wait for my approval before starting Flutter integration" — still standing).
8. **Re-run the Milestone 2 auth integration test** against the new base URL (§4.3).
9. **Update [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md)** to reflect a real, live deployment — including the actual production API URL and admin URL, once they exist.

Steps 2–3 (account creation) and 7 (Flutter code change) each need their own explicit go-ahead, consistent with how every other phase in this project has been gated.

---

*This document supersedes nothing in [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) (the detailed how-to for each step) or [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md)/[PRODUCTION_PREPARATION_REPORT.md](PRODUCTION_PREPARATION_REPORT.md) (why each prior fix was made) — it's the roadmap that sequences them with approval checkpoints. Waiting for approval before any step in §6 begins.*
