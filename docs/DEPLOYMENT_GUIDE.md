# Massar — Deployment Guide (GitHub → Render → Neon)

> **Read this note first.** This guide was written because the environment this AI assistant runs in has no `gh` (GitHub CLI), no `render` CLI, no `neonctl` CLI, and no API tokens for Render/Neon/GitHub. Those three platforms all require either their web dashboard or an authenticated API/CLI session tied to *your* account — the assistant cannot create a GitHub repository, provision a Render service, or provision a Neon database on its own. Everything from here on needs you to act (or to hand over specific credentials so the assistant can act via API/CLI on your behalf — see the note at the end).

**Repository structure — single monorepo, not two separate repos.** Per the project owner's explicit decision, there is exactly **one** Git repository for the whole workspace:

```
massar_workspace/          ← repo root
├── massar/                ← Flutter app (folder name in this codebase;
│                             referred to as "flutter_app/" in planning docs)
├── massar_backend/         ← Laravel API + admin dashboard
└── docs/                  ← this documentation set
```

This matters concretely for Step 3 below: Render needs to be told the backend lives in a **subdirectory** of the repo, not at the repo root.

---

## What's already done for you

- **Nothing has been committed to git yet.** An earlier attempt created a separate repository scoped to just `massar_backend/` — that was removed at the project owner's request in favor of this single-workspace-repo approach, before it was ever pushed anywhere (verified it had no remotes configured first). **You are creating the GitHub repository; the assistant is waiting for that before proceeding further**, per explicit instruction.
- A **workspace-root `.gitignore`** has been prepared (`massar_workspace/.gitignore`) ahead of that, specifically to prevent the `backups/` folder from ever being committed — it contains point-in-time snapshots of `.env` taken before earlier fixes, including one with a real local database password. This exclusion matters *before* the first commit, not after. `massar/.gitignore` and `massar_backend/.gitignore` (Flutter's and Laravel's own, pre-existing ignore rules) continue to apply automatically within their respective folders once this becomes one repo — git applies nested `.gitignore` files together, no consolidation needed.
- All Phase 1–3 backend production-readiness fixes are in the working tree, ready to be part of the first commit whenever it happens: portable `sessions` migration, provider-agnostic storage config, `trustProxies`, explicit `config/cors.php`, documented (not activated) production env vars in `massar_backend/.env.example`. A `massar_backend/.gitignore` gap was also fixed (`storage/framework/views/` was missing its cache-exclusion placeholder, which would have let ~69 compiled Blade cache files be committed as if they were source).

## Step 1 — Create the GitHub repository and push (you do this)

1. Create a **new, empty repository** on GitHub (no README/license/gitignore auto-generated — this workspace already has its own).
2. From the workspace root:
   ```bash
   cd massar_workspace
   git init
   git add -A
   git status --short   # review the file list before committing — confirm no .env,
                         # no backups/, nothing unexpected
   git commit -m "Initial commit: Massar workspace (Flutter app + Laravel backend)"
   git remote add origin https://github.com/<your-username>/<repo-name>.git
   git branch -M main
   git push -u origin main
   ```
3. If you'd rather the assistant do this `git` sequence for you once the empty GitHub repo exists, share the repo URL and either push it yourself or provide a fine-grained personal access token scoped to just that repo (`contents: write`) for one push.

**Do not skip the `git status --short` review before committing** — with two projects now in one repo, it's worth a human glance to confirm nothing unexpected (build artifacts, local config) is about to be committed, even though the `.gitignore` files were prepared and checked in advance.

## Step 2 — Create the Neon PostgreSQL database

1. Sign in at [neon.tech](https://neon.tech), create a new project (any region close to where Render will run).
2. Neon gives you a connection string immediately, e.g.:
   `postgresql://<user>:<password>@<host>/<database>?sslmode=require`
3. **Save this connection string** — you'll paste it into Render's environment variables in Step 4. Do not commit it anywhere.
4. Note the individual pieces too, in case Render needs them split out: host, port (5432), database name, username, password.

## Step 3 — Create the Render Web Service

1. In Render's dashboard: **New → Web Service**, connect the GitHub repo from Step 1.
2. **Root directory**: set this to `massar_backend` — **do not leave it blank**. Since this is a monorepo containing both the Flutter app and the Laravel backend, Render needs to be told explicitly which subdirectory to build from. Getting this wrong (leaving it blank, so Render tries to build from the workspace root) will make the build fail immediately, since there's no `composer.json`/`artisan` at the repo root. Everything below (build command, start command, etc.) runs relative to this root directory, so paths like `storage/`, `bootstrap/cache/` are correct as written.
3. **Runtime**: PHP (Render's native PHP support, or a Dockerfile if you prefer — this guide assumes native PHP).
4. **Build Command**:
   ```bash
   composer install --no-dev --optimize-autoloader && php artisan config:clear
   ```
   Note: **do not** add `php artisan route:cache` to this command — `routes/web.php` has 4 closure-based routes (`/`, `/login` GET+POST, `/logout`) that make route caching fail outright (documented in [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md) §11). `config:cache` is safe to add if you want it; route caching is not, unless those routes are refactored first (not done — flagged as an optional future decision, not part of this deployment).
5. **Start Command**:
   ```bash
   php artisan migrate --force && php artisan storage:link && php artisan serve --host=0.0.0.0 --port=$PORT
   ```
   Running `migrate --force` on every boot is convenient for the first deploy and low-risk for this app (no destructive migrations), but reconsider it once the database has real production data — you may prefer to run migrations as a one-off Render "Job" instead of on every restart, longer-term. `storage:link` is idempotent (safe to run repeatedly) and cheap.
6. **Health check path**: `/up` (already registered in `bootstrap/app.php` — Laravel's default health check route, needs no extra code).

## Step 4 — Configure Environment Variables in Render

Set these in Render's dashboard (Environment tab), **not** in any committed file:

| Variable | Value |
|---|---|
| `APP_NAME` | `Massar` (or your choice) |
| `APP_ENV` | `production` |
| `APP_DEBUG` | `false` |
| `APP_URL` | `https://<your-render-service>.onrender.com` (fill in after Render assigns the URL, then redeploy so it takes effect) |
| `APP_KEY` | Generate fresh — see below, **do not reuse the local dev key** |
| `DB_CONNECTION` | `pgsql` |
| `DB_URL` | The full Neon connection string from Step 2 (simplest — one variable instead of five) |
| `SESSION_DRIVER` | `database` |
| `SESSION_SECURE_COOKIE` | `true` |
| `LOG_CHANNEL` | `stderr` (so logs show up in Render's log viewer — local file logs are invisible and lost on restart) |
| `CACHE_STORE` | `database` |
| `QUEUE_CONNECTION` | `sync` (nothing in this app is actually queued — confirmed by code search; `sync` avoids needing a separate worker process) |
| `FILESYSTEM_DISK` | `local` |
| `FILESYSTEM_PUBLIC_DRIVER` | `local` initially (see Step 8 for switching to object storage) |
| `CORS_ALLOWED_ORIGINS` | `*` initially, tighten later if a browser-based consumer is added |

**Generate the production `APP_KEY` locally** (don't let Render generate one at runtime, and don't reuse the dev key):
```bash
cd massar_backend
php artisan key:generate --show
```
Copy the `base64:...` output into Render's `APP_KEY` variable.

## Step 5 — First Deploy & Migrations

Trigger the first deploy from Render's dashboard. Watch the build/start logs. The start command above runs `php artisan migrate --force` automatically on boot, so migrations run as part of this first deploy. If you'd rather run them manually the first time (recommended, so you can watch for errors before the app starts serving traffic):

1. Temporarily remove `php artisan migrate --force &&` from the Start Command.
2. Deploy once so the service exists.
3. Use Render's "Shell" tab (or a one-off Job) to run:
   ```bash
   php artisan migrate --force
   ```
4. Confirm it completes with no errors (it was verified locally against a disposable database — see [PRODUCTION_PREPARATION_REPORT.md](PRODUCTION_PREPARATION_REPORT.md) — but confirming against the real Neon database once is worth the extra step).
5. Put `php artisan migrate --force &&` back in the Start Command for future deploys, once you're confident.

**Seed the admin account** (via Render's Shell tab, one-off):
```bash
php artisan db:seed --class=AdminSeeder --force
```
Then **change the seeded password immediately** — `admin@syria-tourism.com` / `admin123` is a known default, documented repeatedly in this project's own docs as needing rotation before real use. Change it via the admin dashboard's own UI once logged in, or directly in the database.

## Step 6 — `artisan storage:link`

Already included in the Start Command above (`php artisan storage:link`), which is idempotent. This creates the `public/storage` symlink Laravel needs to serve local-disk files. Note: **if you switch to S3-compatible storage (Step 8), this symlink becomes irrelevant for production traffic** — images are served directly from the bucket's URL instead — but leaving the command in the Start Command is still harmless.

## Step 7 — Verify the Deployment

Once deployed, work through this checklist against the real Render URL (replace `<url>` below):

```bash
# Health check
curl https://<url>/up

# Public browsing endpoints (no auth needed)
curl https://<url>/api/offers
curl https://<url>/api/provinces
curl https://<url>/api/places

# Register a test account and confirm a token comes back
curl -X POST https://<url>/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"name":"Deploy Test","email":"deploytest@example.com","password":"TestPass123","password_confirmation":"TestPass123"}'

# Login with that account
curl -X POST https://<url>/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"deploytest@example.com","password":"TestPass123"}'

# Use the returned token for an authenticated call
curl https://<url>/api/auth/profile -H "Authorization: Bearer <token-from-above>"

# Admin dashboard loads
curl -I https://<url>/login
```

Specifically confirm:
- [ ] `/up` returns 200.
- [ ] `GET /api/offers`, `/api/provinces`, `/api/places` return the standard `{status, message, data}` envelope with real data (assuming Neon has been seeded, or at least doesn't 500).
- [ ] Image URLs in the JSON responses point at `https://<your-render-url>/storage/...` (or your object storage bucket's URL if Step 8 is done) — **not** `localhost` or any local IP.
- [ ] Register → Login → authenticated `/api/auth/profile` call all succeed over HTTPS.
- [ ] `POST /api/auth/logout` with a valid token succeeds, and the token is rejected on a second use.
- [ ] Admin login page (`/login`) loads and returns a 200 (or a redirect, not a 500).
- [ ] Logging in as the seeded (then-rotated) admin account reaches `/admin` and shows the dashboard.
- [ ] `DELETE /api/ratings/{id}` (the Milestone 1 bug fix) works against real data — create a rating, then delete it, confirm no crash.
- [ ] CORS: if/when a browser-based consumer exists, confirm its origin is allowed; not meaningfully testable via curl.

This checklist covers "test every endpoint" at the level that's practical without a full test suite — a proper automated Feature-test pass against the deployed environment remains Milestone 13 scope ([DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)), not something to build ad hoc during first deployment.

## Step 8 — (Recommended before real content is uploaded) Switch storage to an object storage provider

Render's filesystem is ephemeral — anything uploaded via the admin dashboard while `FILESYSTEM_PUBLIC_DRIVER=local` will be lost on the next restart. Before uploading real production images:

1. Create a bucket with any S3-compatible provider — Cloudflare R2 and Backblaze B2 both have workable free tiers; AWS S3 and DigitalOcean Spaces work identically through the same driver.
2. Set in Render: `FILESYSTEM_PUBLIC_DRIVER=s3`, plus `FILESYSTEM_PUBLIC_KEY`, `FILESYSTEM_PUBLIC_SECRET`, `FILESYSTEM_PUBLIC_REGION`, `FILESYSTEM_PUBLIC_BUCKET`, `FILESYSTEM_PUBLIC_ENDPOINT` (your provider's API endpoint), and `FILESYSTEM_PUBLIC_USE_PATH_STYLE=true` if your provider needs it (R2 and most non-AWS providers do).
3. Redeploy. No code or controller changes are needed — this is exactly what Production Prep Phase 2 made possible (see [PRODUCTION_PREPARATION_REPORT.md](PRODUCTION_PREPARATION_REPORT.md)).
4. Re-upload any images added before this switch (they were on the now-replaced local disk and won't have carried over automatically).

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| 500 on every request | `APP_KEY` missing/invalid, or DB unreachable | Check Render logs (now visible if `LOG_CHANNEL=stderr` is set); confirm `DB_URL`/`APP_KEY` are set |
| Images 404 | `storage:link` didn't run, or wrong `APP_URL` | Confirm Start Command ran `storage:link`; confirm `APP_URL` matches the real Render URL exactly (including `https://`) |
| Migration fails on first deploy | Should not happen — the fresh-migrate blocker was fixed and verified (Phase 2) | If it still fails, capture the exact error and treat as a new bug, don't assume it's the old one |
| Admin login always fails | Seeder not run, or password not yet rotated | Run the `AdminSeeder` from Step 5; confirm you're using the current password |
| CORS errors in a browser console | `CORS_ALLOWED_ORIGINS` too restrictive, or the requesting origin genuinely isn't allowed | Add the origin explicitly; don't just set to `*` if `supports_credentials` will ever need to be `true` (browsers reject `*` with credentialed requests — not currently a concern since this app uses token auth, not cookies, for the API) |
| Flutter app can't reach the API | Flutter's base URL still points at a dev address | This is expected until the (separately-gated) Flutter integration step — see [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md) |

---

## If you'd rather the assistant drive Render/Neon directly

The assistant has no Render or Neon API tokens in this session. If you want it to provision these platforms programmatically instead of you clicking through dashboards, you would need to provide:
- A **Render API key** (Account Settings → API Keys) — lets the assistant create/configure the web service and env vars via `curl` against Render's REST API.
- A **Neon API key** (Account Settings → API Keys) — lets the assistant create the project/database via Neon's REST API.

Handing over API keys is a meaningful trust decision — treat it the same as handing over a password. If you'd rather not, working through this guide yourself and sharing back the resulting URLs (Render service URL, and confirmation the database is reachable) is equally valid; the assistant can then help verify/troubleshoot from there using the checklist in Step 7.

---

*No deployment has been performed by the assistant, and no commit has been made yet — this workspace is waiting on the project owner to create the GitHub repository (Step 1) before anything is pushed. This is a guide, not a log of actions taken. See [PRODUCTION_STATUS.md](PRODUCTION_STATUS.md) for what's actually true right now.*
