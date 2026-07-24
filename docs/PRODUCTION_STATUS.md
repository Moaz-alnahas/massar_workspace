# Massar — Production Status

> Factual snapshot of what has and has not actually happened, as of 2026-07-24 (updated for the single-monorepo repository decision). This file exists specifically so "prepared for deployment" is never confused with "deployed." Update this file, not your memory of what was intended, whenever deployment state changes.

---

## Is it deployed? **No.**

- ❌ **No git repository exists anywhere in the workspace right now.** An earlier version of this file described a `massar_backend`-only repository — that was created, then **removed at the project owner's explicit request** in favor of a single repository for the whole workspace (`massar/` + `massar_backend/` together). It had no remotes and was never pushed anywhere, so removing it had no external effect. See [CHANGELOG.md](CHANGELOG.md) for both the creation and removal.
- ❌ Not pushed to GitHub — there is nothing to push yet; **the project owner is creating the GitHub repository**, per their explicit instruction to wait.
- ❌ No Render Web Service exists.
- ❌ No Neon PostgreSQL database exists.
- ❌ **There is no production API URL. There is no admin URL.** Any URL that looks like one elsewhere in this documentation set (e.g. in [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) examples) is a placeholder, not a real address.

## Repository structure decision

Single monorepo, not separate repos per project:

```
massar_workspace/          ← repo root (once created)
├── massar/                ← Flutter app
├── massar_backend/         ← Laravel API + admin dashboard
└── docs/
```

A workspace-root `.gitignore` (`massar_workspace/.gitignore`) has been prepared in advance — specifically to exclude the `backups/` folder, which contains point-in-time snapshots of `massar_backend/.env` (including one with a real local database password) taken before earlier fixes in this project. This exists *before* the first commit so that folder is never accidentally included. `massar/.gitignore` and `massar_backend/.gitignore` (each project's own pre-existing rules) continue to apply automatically once nested inside one repo.

## Why: a tooling gap, not a decision to stop

The environment this assistant operates in has `git` available, but **no `gh` (GitHub CLI), no `render` CLI, no `neonctl` CLI, and no API tokens for GitHub, Render, or Neon**. All three platforms require either their web dashboard (which needs a human, or a browser session logged into your account) or an authenticated API/CLI session tied to your credentials. The assistant cannot create a GitHub repository, provision a Render service, or provision a Neon database without one of those. This was verified directly (checked `gh`, `render`, `neonctl` availability — none installed) rather than assumed, before making any claims about what could be done.

## What has actually been done

1. **Working tree is ready for a first commit, but nothing has been committed.** All Phase 1–3 backend production-readiness fixes exist as real files in `massar_backend/` — see [PRODUCTION_PREPARATION_REPORT.md](PRODUCTION_PREPARATION_REPORT.md) and the [CHANGELOG.md](CHANGELOG.md) entries for 2026-07-24. Summarized:
   - The fresh-database migration blocker (duplicate `sessions` table) is fixed and was verified against a real disposable database.
   - Storage is provider-agnostic via environment variables (defaults to local disk, unchanged; switchable to any S3-compatible provider with zero code changes).
   - `trustProxies` is configured for Render's reverse proxy.
   - An explicit `config/cors.php` now exists (previously absent, meaning CORS behavior was implicit).
   - `.env.example` documents (without activating) `SESSION_SECURE_COOKIE`, `LOG_CHANNEL=stderr`, `CORS_ALLOWED_ORIGINS`, and PostgreSQL connection examples.
   - A `.gitignore` gap was found and fixed in `massar_backend/`: `storage/framework/views/` was missing the placeholder that excludes compiled Blade cache files (would have let ~69 generated files be committed as source).
2. **A workspace-root `.gitignore` has been prepared** (`massar_workspace/.gitignore`), specifically excluding `/backups/` (contains a real local DB password in an old `.env` snapshot) and local tool-config directories, ahead of the first commit — see Repository structure decision above.
3. **[DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)** was rewritten for the single-monorepo structure, including the critical Render "Root Directory = `massar_backend`" setting that a monorepo requires.

## What has NOT been done (and why)

| Requested task | Status | Why not done |
|---|---|---|
| Create the GitHub repository | Not done | This is explicitly the project owner's step — instructed to wait |
| Initial commit / push to GitHub | Not done | Waiting on the GitHub repository to exist first, per explicit instruction to not continue |
| Configure Render Web Service | Not done | Depends on the GitHub repo existing; also no Render API token or CLI access |
| Configure Neon PostgreSQL | Not done | No Neon API token or CLI access |
| Configure environment variables (on Render) | Not done | Depends on the Render service existing first |
| Run migrations (against Neon) | Not done | Depends on the Neon database existing first (the *fix* to the migration was verified locally against a disposable database — that is not the same as running it against real Neon) |
| Verify storage/images, Sanctum, every endpoint, login, guest mode, favorites, search, ratings, offers, provinces, places — all *in production* | Not done | All of these require a reachable deployed URL, which doesn't exist yet. (Equivalent local verification — API contract, migration correctness, URL generation — **was** done in Phase 2, see [PRODUCTION_PREPARATION_REPORT.md](PRODUCTION_PREPARATION_REPORT.md).) |
| Verify authentication over HTTPS, CORS, database connectivity — in production | Not done | Same reason — no live HTTPS endpoint exists to test against |

## What happens next

**Explicitly paused, per instruction: waiting for the project owner to create the GitHub repository.** Once that exists, described in full in [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md):

1. **You (or the assistant, once you confirm) run the `git init`/`add`/`commit`/`push` sequence** from the workspace root against the new repo.
2. From there, Neon/Render setup proceeds as before — either you drive it through their dashboards and share back the resulting URLs, or you provide Render/Neon API keys for the assistant to drive provisioning directly (not assumed by default — handing over API keys is a meaningful trust decision).

**Per your own instruction and the standing project rules, this file exists to make sure any future approval is being given to something real, not to a claim.**

---

*This file must be updated the moment any of the "Not done" items above actually happens — not left saying "not deployed" after a real deployment occurs, and not changed to claim deployment before it genuinely happens.*
