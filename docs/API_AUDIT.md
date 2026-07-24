# Massar — API Audit

> Produced 2026-07-14, before Milestone 2. Every finding below was verified directly against current source (`routes/api.php`, `routes/web.php`, all `app/Http/Controllers/Api/*`, `app/Http/Resources/*`, `app/Traits/ApiResponse.php`, `app/Http/Middleware/*`, `app/Models/User.php`, and the `users` table migrations) and, for the routing-precedence findings, against a live local test run. No code was modified to produce this document — one route table dump and a handful of unauthenticated `curl` GETs against a temporary local `php artisan serve` instance were used for verification only; the server was stopped afterward.

---

## 0. Headline Findings (read this first)

Four things in this audit are **new** — not previously documented in [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md) or [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md), and two of them directly correct statements those documents currently make:

1. **`GET /api/provinces/{id}` actually requires authentication in practice, contradicting its own source code's apparent intent.** `routes/api.php` declares this route twice: once via `Route::apiResource('provinces', ...)` inside the `auth:sanctum` group (line 33, using route parameter `{province}`), and once "publicly" later in the file (lines 55/64, using parameter `{id}`). Because Laravel treats `{province}` and `{id}` as *different* dynamic route patterns even though they match identical URLs, and matches dynamic routes in registration order, **the earlier auth-required route wins every time** — the later "public" declaration is dead code. Verified live: an unauthenticated `GET /api/provinces/1` returns `401 {"message":"Unauthenticated."}`. [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §9 currently lists this endpoint as `none` (public) — **that line is wrong and is corrected below and in that document.**
2. **There is no way to create, update, or delete an Offer through the API at all.** `routes/api.php` registers only `GET /api/offers`. `OfferController::store/show/update/destroy` all exist and are fully implemented, but zero routes point to them. [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §9 currently lists `POST /offers` as routed with `sanctum` auth — **that is incorrect; no such route exists.** Offers can currently only be managed through the Admin dashboard.
3. **`POST /api/auth/guest` (guest login) is completely broken.** It queries and writes a `device_id` column on the `users` table that does not exist anywhere in the schema (checked all three `users`-related migrations and `User::$fillable`). Every call to this endpoint will throw a database error (`Unknown column 'device_id'`). This was previously documented as a working, implemented endpoint.
4. **`GET /api/places` and `GET /api/places/{id}` return differently-shaped JSON for the same resource.** `index()` returns the raw paginated Eloquent collection (`$this->successResponse($places)`), while `show()` wraps the result in `PlaceResource`. This means, among other things, `images` is an array of *relative storage paths* in the list response but an array of *full URLs* in the detail response. This has direct, immediate relevance to Milestone 3 (price masking must be added in a way that actually covers both paths, or `index()` must be fixed to use the Resource first).

A fifth, non-code finding: the `SanitizeInput` middleware runs `strip_tags()` + `htmlspecialchars()` over **every string field on every sanitized request**, with no field-name allowlist/denylist. That includes passwords, emails, and search queries. See §5.

---

## 1. Endpoint-by-Endpoint Audit

Legend: **Impl.** = implemented in a controller · **Routed** = registered in `routes/api.php`/`routes/web.php` · **Flutter** = called anywhere in `massar/lib` today (verified by grepping every `dioService.get/post/put/delete` call site — there is exactly **one** in the whole app) · **Format** = follows the standard `{status, message, data}` envelope from the `ApiResponse` trait.

### Auth

| Endpoint | Impl. | Routed | Used by Flutter | Planned later | Format | Auth required | Middleware | Secure? | Notes |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|---|---|
| `POST /api/auth/login` | ✅ | ✅ | ❌ | ✅ M2 | ✅ | No | rate-limit 10/1, sanitize | ✅ | `Auth::attempt()` pattern is a little unusual for an API-only flow (it's the session-guard credential check, just used to then mint a Sanctum token) but functions correctly. Password `min:6` only — weak. |
| `POST /api/auth/register` | ✅ | ✅ | ❌ | ✅ M2 | ✅ | No | rate-limit 10/1, sanitize | ✅ | Same weak-password note. |
| `POST /api/auth/guest` | ✅ (broken) | ✅ | ❌ | ✅ M2 (planned) | ✅ | No | rate-limit 10/1, sanitize | ❌ **Broken** | References a `device_id` column that does not exist on `users`. Every call throws a DB error. See §0.3 and §4. |
| `GET /api/auth/google`, `/google/callback` | ✅ | ✅ | ❌ | Unclear | ✅ | No | rate-limit 10/1, sanitize | ⚠️ | Functions if Google OAuth credentials are configured (not verified here — out of scope, no live OAuth test performed). `.env` has no Google client ID/secret entries checked in this audit; confirm before relying on this in Milestone 2. |
| `GET /api/auth/facebook`, `/facebook/callback` | ✅ | ✅ | ❌ | Unclear | ✅ | No | rate-limit 10/1, sanitize | ⚠️ | Same caveat as Google. |
| `GET /api/auth/profile` | ✅ | ✅ | ❌ | ✅ M2 | ✅ | Yes (sanctum) | sanctum, sanitize | ✅ | |
| `PUT /api/auth/profile` | ✅ | ✅ | ❌ | ✅ M8 | ✅ | Yes (sanctum) | sanctum, sanitize, rate-limit 20/1 | ✅ | |
| `POST /api/auth/change-password` | ✅ | ✅ | ❌ | ✅ M8 | ✅ | Yes (sanctum) | sanctum, sanitize, rate-limit 5/1 | ✅ | |
| `POST /api/auth/logout` | ✅ | ✅ | ❌ | ✅ M2 | ✅ | Yes (sanctum) | sanctum, sanitize | ✅ | Deletes only the current token (`currentAccessToken()->delete()`), correct scoping. |

### Provinces

| Endpoint | Impl. | Routed | Used by Flutter | Planned later | Format | Auth required (as written) | Auth required (actual) | Middleware | Secure? | Notes |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|---|---|
| `GET /api/provinces` | ✅ | ✅ (×3, see §3) | ❌ | ✅ M7 | ✅ | Intended public | **Public** (confirmed, verified live 200) | sanitize, rate-limit 60/1 | ⚠️ | No pagination — loads every row every call. Triple-declared (§3). |
| `GET /api/provinces/{id}` | ✅ | ✅ (×2, see §3) | ❌ | ✅ M7 | ⚠️ non-standard | Intended public | **Requires auth in practice** (verified live 401) — see §0.1 | sanctum (the route that actually wins) | ❌ | Response shape is `{province, places, offers}` — a hand-built nested object, not the plain `ProvinceResource` shape used elsewhere. This is both a routing bug and a format inconsistency. |
| `POST /api/provinces` | ✅ | ✅ | ❌ | Admin only, not Flutter | ✅ | Yes (sanctum) | Yes | sanctum, sanitize, rate-limit 30/1 | ⚠️ | No admin-role check — any authenticated user can create a province, not just admins. Flagged in [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md) §13 already; still true. |
| `PUT /api/provinces/{province}` | ✅ | ✅ | ❌ | Admin only | ✅ | Yes (sanctum) | Yes | sanctum, sanitize, rate-limit 30/1 | ⚠️ | Same no-admin-check concern. |
| `DELETE /api/provinces/{province}` | ✅ | ✅ | ❌ | Admin only | ✅ | Yes (sanctum) | Yes | sanctum, sanitize, rate-limit 30/1 | ⚠️ | Same. |

### Places

| Endpoint | Impl. | Routed | Used by Flutter | Planned later | Format | Auth (as written) | Auth (actual) | Middleware | Secure? | Notes |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|---|---|
| `GET /api/places` | ✅ | ✅ (×2, see §3) | ❌ | ✅ M6/M7 | ❌ **not standard** | Intended public | Public (confirmed live 200) | sanitize, rate-limit 60/1 | ⚠️ | Returns the **raw Eloquent paginator**, not `PlaceResource::collection()`. `images` is relative paths, not URLs, here — differs from `show`. See §0.4. |
| `GET /api/places/{id}` | ✅ | ✅ | ❌ | ✅ M7 | ✅ | Yes (sanctum) | Yes (confirmed live 401) | sanctum, sanitize | ❌ | Violates the confirmed Guest Mode business rule ([PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3) — place detail must be guest-browsable. Already tracked as Milestone 3 work; this audit reconfirms it empirically rather than by reading the route file alone. |
| `POST /api/places` | ✅ | ✅ | ❌ | Admin only | ✅ | Yes (sanctum) | Yes | sanctum, sanitize | ⚠️ | No admin-role check, same pattern as provinces. |
| `PUT /api/places/{id}` | ✅ | ✅ | ❌ | Admin only | ✅ | Yes (sanctum) | Yes | sanctum, sanitize | ⚠️ | Same. |
| `DELETE /api/places/{id}` | ✅ | ✅ | ❌ | Admin only | ✅ | Yes (sanctum) | Yes | sanctum, sanitize | ⚠️ | Same. |

### Offers

| Endpoint | Impl. | Routed | Used by Flutter | Planned later | Format | Auth | Middleware | Secure? | Notes |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|---|---|
| `GET /api/offers` | ✅ | ✅ | ✅ **yes — the only endpoint Flutter calls today** | Already used, needs Guest Mode rework (M3) | ✅ | No | sanitize, rate-limit 60/1 | ⚠️ | Uses `OfferResource::collection()` correctly. Currently returns `price`/`discount` unmasked to everyone — the exact gap Milestone 3 exists to close. |
| `POST /api/offers` | ✅ (unroutable) | ❌ **not routed** | n/a | Admin only, if routed | ✅ | — | — | n/a | Fully implemented (validates province/place exclusivity correctly) but unreachable. See §2. |
| `GET /api/offers/{id}` | ✅ (unroutable) | ❌ **not routed** | n/a | Possibly, for an offer detail screen | ✅ | — | — | n/a | See §2. |
| `PUT /api/offers/{id}` | ✅ (unroutable) | ❌ **not routed** | n/a | Admin only, if routed | ✅ | — | — | n/a | See §2. |
| `DELETE /api/offers/{id}` | ✅ (unroutable) | ❌ **not routed** | n/a | Admin only, if routed | ✅ | — | — | n/a | See §2. |

### Ratings

| Endpoint | Impl. | Routed | Used by Flutter | Planned later | Format | Auth | Middleware | Secure? | Notes |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|---|---|
| `POST /api/ratings` | ✅ | ✅ | ❌ | ✅ M5 | ✅ | Yes (sanctum) | sanctum, sanitize, rate-limit 10/1 | ✅ | Correct upsert-by-`(user_id, place_id)` logic. |
| `PUT /api/ratings/{id}` | ✅ | ✅ | ❌ | ✅ M5 | ✅ | Yes (sanctum) | sanctum, sanitize, rate-limit 10/1 | ✅ | Correct ownership check. |
| `DELETE /api/ratings/{id}` | ✅ | ✅ | ❌ | ✅ M5 | ✅ | Yes (sanctum) | sanctum, sanitize, rate-limit 10/1 | ✅ | **Fixed in Milestone 1** (2026-07-14) — was crashing on every call; verified working, see [CHANGELOG.md](CHANGELOG.md). |
| `GET .../ratings` (`userRatings`) | ✅ (unroutable) | ❌ **not routed** | n/a | ✅ M5 needs this | ✅ | — | — | n/a | See §2 — no route exists under any path today; the path shown in [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) as "likely `/api/ratings/mine`" is a guess, not a fact. Confirmed here: **it does not exist**. |
| `GET places/{placeId}/ratings` (`placeRatings`) | ✅ (unroutable) | ❌ **not routed** | n/a | ✅ M5 needs this (viewing ratings is guest-browsable per Guest Mode) | ✅ | — | — | n/a | Same — confirmed unrouted, not just unconfirmed. |

### Favorites

| Endpoint | Impl. | Routed | Used by Flutter | Planned later | Format | Auth | Middleware | Secure? | Notes |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|---|---|
| `GET /api/favorites` | ✅ | ✅ | ❌ | ✅ M4 | ❌ non-standard | Yes (sanctum) | sanctum, sanitize, rate-limit 30/1 | ✅ | Returns `{data, pagination}`, not the `ApiResponse` envelope shape for `data`'s inner contents (it's nested one level deeper than every other list endpoint). Tracked in [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) Milestone 9. |
| `POST /api/favorites` | ✅ | ✅ | ❌ | ✅ M4 | ✅ | Yes (sanctum) | sanctum, sanitize, rate-limit 20/1 | ✅ | Correct duplicate check (409). |
| `DELETE /api/favorites/{id}` | ✅ | ✅ | ❌ | ✅ M4 | ✅ | Yes (sanctum) | sanctum, sanitize, rate-limit 20/1 | ✅ | `{id}` is actually `place_id`, not a favorite row ID — works correctly but the parameter name in the route (`{id}`) is misleading; consider renaming to `{placeId}` for clarity in a future cleanup (cosmetic, not a bug). |
| `GET /api/favorites/check/{placeId}` | ✅ (unroutable) | ❌ **not routed** | n/a | ✅ M4 needs this | ✅ | — | — | n/a | See §2. |
| `POST /api/favorites/toggle/{placeId}` | ✅ (unroutable) | ❌ **not routed** | n/a | ✅ M4 needs this | ✅ | — | — | n/a | See §2. |

### Search

| Endpoint | Impl. | Routed | Used by Flutter | Planned later | Format | Auth (as written) | Auth (actual) | Middleware | Secure? | Notes |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|---|---|
| `GET /api/search` | ✅ | ✅ | ❌ | ✅ M6 | ❌ non-standard | Yes (sanctum) | Yes (confirmed live 401) | sanctum, sanitize, rate-limit 60/1 | ❌ | Violates Guest Mode rule — Smart Search must be guest-accessible ([PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3). Response also uses a bespoke `{data, pagination, filters}` shape, not the standard envelope's inner contents. Both issues are Milestone 3/9 scope respectively. |
| `GET /api/search/provinces` (`searchProvinces`) | ✅ (unroutable) | ❌ **not routed** | n/a | ✅ M6, if scoped in | ✅ | — | — | n/a | See §2. |
| `GET /api/search/offers` (`searchOffers`) | ✅ (unroutable) | ❌ **not routed** | n/a | ✅ M6, if scoped in | ✅ | — | — | n/a | See §2. |
| `GET /api/search/top-rated` (`topRatedPlaces`) | ✅ (unroutable) | ❌ **not routed** | n/a | ✅ M6, if scoped in | ✅ | — | — | n/a | See §2. |
| `GET /api/search/popular-provinces` (`popularProvinces`) | ✅ (unroutable) | ❌ **not routed** | n/a | ✅ M6, if scoped in | ✅ | — | — | n/a | See §2. |

### Admin (web guard, session-based, `routes/web.php`)

| Endpoint group | Impl. | Routed | Used by Flutter | Format | Auth | Middleware | Secure? | Notes |
|---|:-:|:-:|:-:|:-:|:-:|---|---|---|
| `GET /login`, `POST /login`, `POST /logout` | ✅ | ✅ | n/a (not part of the mobile app) | Blade views, n/a | Session | `guest` (login) / none (logout) | ⚠️ | `POST /logout` has **no auth middleware at all** — technically callable by anyone, though its effect (logging out "the current session," which is none if not logged in) is harmless. Not a real vulnerability, but worth tidying: an unauthenticated `POST /logout` currently just no-ops rather than 404s/403s. |
| `/admin/*` (Dashboard, Provinces, Places, Offers, Users, Ratings) | ✅ | ✅ | n/a | Blade views, n/a | Session + `role=admin` | `auth`, `admin` | ✅ | Correctly gated. Not covered by `SanitizeInput` (that middleware is only in the API group) — Blade's default output escaping covers XSS-on-render, but raw stored data isn't sanitized the same way API input is. Pre-existing finding, still true. |

---

## 2. Implemented-But-Not-Routed Endpoints — Full Disposition

Twelve controller methods exist, are fully implemented, and have **zero** route pointing to them. For each: why it exists, whether it should be exposed, whether Flutter needs it, and whether to remove or keep internal.

| Method | Why it exists | Should it be exposed? | Will Flutter need it? | Remove or keep? |
|---|---|---|---|---|
| `OfferController::store` | Written to let the API create offers, mirroring the Admin controller's capability — likely intended as a second way to manage offers (e.g. from a future partner/vendor app) or simply written ahead of routing and never finished. | **Yes, if any non-admin-dashboard client should ever create offers.** Currently offers can only be created via Admin. If that's the permanent intent, this method is genuinely dead and should be deleted rather than left as a trap for a future developer to route without noticing it lacks an admin-role check. | Not for the current Guest Mode / browsing scope. Only relevant if a future "vendor self-service" feature is planned — nothing in the current docs suggests that. | **Decision needed from you**: route it (with an admin-role check added, since it currently has none) or delete it as dead code. Default recommendation: delete, since the Admin dashboard already covers this and duplicate write paths for the same resource is exactly the kind of drift [AI_RULES.md](AI_RULES.md) warns against ("never duplicate APIs"). |
| `OfferController::show` | Natural REST completion of the resource — likely written expecting an `apiResource`/explicit route that was never added. | **Yes** — an offer detail endpoint is low-risk (read-only, no write) and directly useful once Milestone 7 builds real navigation from offer cards into a detail view. | **Yes, plausibly** — if offers ever get their own detail screen (currently they don't; offers are only shown as cards). Not committed to any milestone yet. | **Keep and route** when/if an offer detail screen is scoped — flag to add explicitly to Milestone 7 or a follow-up, don't route speculatively before there's a consumer. |
| `OfferController::update` | Same as `store`. | Same reasoning as `store`. | No, not for Flutter under current scope. | Same disposition as `store` — bundle the decision together, they're the same underlying question ("should the API manage offers, or only Admin?"). |
| `OfferController::destroy` | Same as `store`. | Same reasoning as `store`. | No. | Same disposition as `store`. |
| `RatingController::userRatings` | Clearly intended to back a "my ratings" list (e.g. for a profile screen). | **Yes.** | **Yes** — useful for a "your reviews" section, though not explicitly named in the current milestone plan. | **Route it** once Milestone 5 (Ratings) is scoped in detail — low risk, read-only, already correctly scoped to the authenticated user via `$request->user()->id`. |
| `RatingController::placeRatings` | Backs "show all reviews for this place" on a place detail screen. | **Yes** — this is core browsing content per the Guest Mode rule (viewing ratings requires no login). | **Yes**, directly needed by Milestone 5/7 (place detail screen showing reviews). | **Route it as a public endpoint** (no `auth:sanctum`) when Milestone 5/7 lands — reviewing is browsing, not a restricted action. |
| `FavoriteController::checkFavorite` | Lets a client ask "is this place already favorited by me" without fetching the whole favorites list — useful for rendering a filled/unfilled heart icon on a place card. | **Yes.** | **Yes**, directly — Milestone 4 (Favorites) will want this to avoid re-fetching the whole list per card. | **Route it** as part of Milestone 4. |
| `FavoriteController::toggleFavorite` | Single-call add-or-remove, more convenient for a UI toggle button than separate `POST`/`DELETE` calls. | **Yes.** | **Yes**, directly — this is a better fit than `store`+`destroy` for a tap-to-toggle heart icon. | **Route it** as part of Milestone 4; likely the *preferred* favorite endpoint for the UI, with `store`/`destroy` kept for any case needing an explicit add-only or remove-only action. |
| `SearchController::searchProvinces` | Lets a client search provinces by name/description independent of the place-search endpoint. | **Yes, if the Search screen offers a "provinces" tab/mode**, not yet confirmed in the UI design. | **Maybe** — depends on whether Milestone 6's Search UI includes province search or only place search. Not yet decided. | **Hold** — don't route until Milestone 6's UI scope confirms whether province search is in or out. Flag as an open question for that milestone's planning, not this one. |
| `SearchController::searchOffers` | Same idea for offers. | Same — depends on UI scope. | **Maybe.** | **Hold**, same reasoning as `searchProvinces`. |
| `SearchController::topRatedPlaces` | Backs a "top rated" discovery section, plausibly for the Home tab. | **Yes, if the Home tab ever adds a "top rated near you" section** — not currently planned in any milestone. | **Maybe** — nothing currently commits to this UI. | **Hold** — genuinely useful, low-risk, read-only, public per Guest Mode rules once routed, but route only when a concrete screen consumes it, per [AI_RULES.md](AI_RULES.md) ("never invent APIs" cuts both ways — don't leave dead routes lying around either, prefer routing on demand). |
| `SearchController::popularProvinces` | Backs a "popular provinces" discovery section. | Same as `topRatedPlaces`. | **Maybe.** | **Hold**, same reasoning. |

**Summary recommendation**: route `placeRatings`, `checkFavorite`, and `toggleFavorite` as part of their respective milestones (5 and 4) since those milestones already explicitly need them. Get an explicit decision on the four `OfferController` write methods (route with an admin check added, or delete) before Milestone 2 touches anything auth-related, since Milestone 2's login work will make these callable in practice for the first time by any authenticated user, not just conceptually reachable in source. Leave `userRatings` and the four remaining `SearchController` discovery methods unrouted until their consuming screens are actually scoped — routing them now would be speculative.

---

## 3. Duplicate & Conflicting Route Declarations

`routes/api.php` currently declares the following URIs more than once:

| URI + Method | Declared at | Effective winner | Why |
|---|---|---|---|
| `GET provinces` | Line 33 (`apiResource`, auth), line 52 (public), line 63 (public, exact duplicate of line 52) | **Public** (line 63, the last one) | Laravel's router resolves *exact-match* static routes (no `{param}`) through a lookup keyed by method+URI; the last registration for an identical key overwrites earlier ones. Verified live: returns 200 unauthenticated. |
| `GET provinces/{id}` vs `provinces/{province}` | Line 33 (`apiResource`, param `{province}`, auth), line 55 (param `{id}`, public), line 64 (param `{id}`, public, duplicate of 55) | **Auth-required** (line 33, the first one) | These are *dynamic* routes with different parameter names, so Laravel does not treat them as the same key — it falls through to trying each compiled pattern in registration order and uses the first match. The auth-required one was registered first. Verified live: returns 401 unauthenticated. **This is the opposite resolution rule from the case above**, which is exactly why it went unnoticed — the two duplicate situations behave differently. |
| `GET places` | Line 58 (public), line 65 (public, exact duplicate) | Public (harmless — both point to the identical public route) | Same exact-match overwrite behavior, but both declarations are identical in effect, so no bug results here, just redundant lines. |

**Recommendation** (already tracked as [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) Milestone 9, but now more urgent given the `provinces/{id}` finding): collapse to one declaration per URI, remove the `apiResource` shorthand for `provinces` (or exclude `index`/`show` from it via `->only([...])`) so a single, deliberately-public `GET provinces`/`GET provinces/{id}` pair exists, with `store`/`update`/`destroy` declared separately under `auth:sanctum`. Given the `provinces/{id}` bug directly blocks the confirmed Guest Mode business rule, **fixing this specific duplication should move into Milestone 3's scope** rather than waiting for the general Milestone 9 cleanup — flagged for your decision when Milestone 3 is planned.

---

## 4. `guestLogin` — Full Detail

`AuthController::guestLogin()` (lines 71–93):
```php
$validator = Validator::make($request->all(), [
    'device_id' => 'required|string|unique:users,device_id',
]);
...
$user = User::firstOrCreate(
    ['device_id' => $request->device_id],
    ['provider' => 'guest', 'name' => 'Guest-' . rand(1000,9999)]
);
```

- The `unique:users,device_id` validation rule alone will throw a `QueryException` the moment it runs, because Laravel's `unique` rule executes a `SELECT ... WHERE device_id = ?` against a column that doesn't exist.
- Checked all three `users`-table migrations (`0001_01_01_000000_create_users_table.php`, `2026_03_21_232634_modify_users_table_add_auth_fields.php`, `2026_03_22_000324_add_role_to_users_table.php`) and `User::$fillable` — `device_id` appears nowhere except this one controller method.
- **This endpoint has never worked.**

**Relevant to Milestone 2 planning**: the confirmed Guest Mode business rule ([PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3) describes guest *browsing* as needing no account at all — it does not actually require a "guest account" concept tied to a device ID. The original [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) draft (written before the Guest Mode rule was confirmed) speculated that `guestLogin` existed to let guest actions "carry over" if later upgraded — but the confirmed rule never asked for that; it only asks for anonymous browsing plus a sign-in-then-resume gate on restricted actions. **Question for you, not assumed**: do you still want a device-tied guest account (which would require adding a `device_id` migration and fixing this endpoint), or does the confirmed Guest Mode rule make this endpoint unnecessary — in which case it should probably be left broken-and-unrouted-from-Flutter (not fixed, not called) rather than have engineering effort spent repairing a feature the new business rule may have superseded? Recommend deferring a decision here to whoever owns product scope, and explicitly **not** including `guestLogin` in Milestone 2's Flutter work until that's resolved.

---

## 5. Response Format Consistency

Endpoints using the standard `ApiResponse` envelope correctly: `AuthController` (all methods), `ProvinceController::index/store/update/destroy`, `PlaceController::show/store/update/destroy`, `OfferController` (all, though only `index` is reachable), `RatingController` (all).

Endpoints that deviate:
- `ProvinceController::show` — wraps the payload in `{province, places, offers}` instead of a flat resource.
- `PlaceController::index` — returns the raw Eloquent paginator instead of `PlaceResource::collection()` (see §0.4).
- `FavoriteController::index` — nests `{data, pagination}` inside the envelope's `data` key, one level deeper than every other paginated list.
- `SearchController::index` — nests `{data, pagination, filters}`, same issue as Favorites plus an extra key.

All four are pre-existing findings (three were already known; `PlaceController::index` is newly confirmed here as a *format* issue, not just something to note for Milestone 3). Standardization is Milestone 9 scope; not blocking for Milestone 2.

## 6. Input Sanitization — Scope Concern

`SanitizeInput` (applied to the entire API group except nothing — it's global) runs `strip_tags()` then `htmlspecialchars(..., ENT_QUOTES, 'UTF-8')` on **every string value of every request field**, with no allowlist. Concretely:
- A registration password like `Str0ng&Pass"1` becomes `Str0ng&amp;Pass&quot;1` before hashing — self-consistent (login re-applies the same transform) so login still works, but the user's *actual usable password character set* is silently narrower than they'd expect, and this would corrupt any future integration that hashes/compares the password outside this exact request pipeline.
- A place/province `name` or `description` containing `&`, `'`, `"`, `<`, `>` gets HTML-entity-encoded before storage. Since Flutter's `Text()` widget does **not** decode HTML entities, a stored value like `Mario&#039;s Pizza` would display literally as `Mario&#039;s Pizza` in the app, not `Mario's Pizza`. This is a real, user-visible data-integrity bug waiting to happen the first time content with an apostrophe or ampersand is entered (very likely for a hospitality app — restaurant names commonly contain apostrophes and ampersands).

This wasn't part of the original per-endpoint bug list because it's cross-cutting rather than tied to one route, but it affects every writable field in the system. **Recommend flagging this for a dedicated fix** (likely scoped as new Milestone 9 or 13 work — either stop double-encoding for storage and only sanitize at render/output time, or scope the middleware to specific known-dangerous fields rather than everything) rather than folding it into Milestone 2, since Milestone 2 doesn't touch content-entry fields.

## 7. Corrections Made to Existing Documentation

Given the "documentation must always reflect current state" rule, the following factual corrections were applied to [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §9 as part of this audit (see [CHANGELOG.md](CHANGELOG.md) for the dated entry):
- `GET /api/provinces/{id}` — auth column corrected from `none` to reflect the actual (buggy) auth-required behavior, with a pointer to this document for the full explanation.
- `POST /api/offers` — removed from the routed-endpoints table; offers write operations moved to the "not routed" list with a pointer here.
- `POST /api/auth/guest` — annotated as broken, with a pointer here.

No other documents were changed. [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md) is a point-in-time analysis snapshot and is intentionally left as-is (it already carries a "read-only analysis" framing) rather than retroactively edited; this audit supersedes it for these specific facts.

---

*This audit is the reference for Milestone 2 planning below. Re-run a targeted version of it (route list + live unauthenticated checks) after Milestone 3 lands, since that milestone changes auth requirements on several of the endpoints flagged here.*
