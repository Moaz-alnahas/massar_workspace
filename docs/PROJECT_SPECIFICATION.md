# Massar — Project Specification

> **This document reflects the current state of the codebase as of 2026-07-14.**
> It must be updated whenever architecture, schema, endpoints, or conventions change (see [AI_RULES.md](AI_RULES.md)). It is descriptive, not aspirational — if something below is inconsistent with the code, the code wins and this doc should be corrected.

---

## 1. Project Purpose

Massar ("مسار") is a tourism discovery platform for Syria. It lets users browse **provinces**, discover **places** (restaurants and hotels) within them, view **promotional offers**, **favorite** and **rate** places, and **search** across the catalog. It consists of:

- A **Laravel REST API** backing a Flutter mobile client, plus a session-based **admin dashboard** for content management.
- A **Flutter mobile app** (Android/iOS/desktop/web via Flutter's multi-platform support) that consumes the API.

## 2. Business Goals

- Give travelers a single place to discover tourist destinations by province and see curated restaurants/hotels within each.
- Surface time-limited **offers** (province-wide or place-specific) to drive engagement and partner value.
- Let users build a personal shortlist via **favorites** and contribute **ratings** that feed each place's aggregate score.
- Give the operations/content team (via the admin dashboard) full control over provinces, places, and offers without needing backend access.
- Support both registered users (email/password, Google, Facebook) and **guest** users (device-id based), so browsing has minimal friction.

## 3. Flutter Architecture

- **Package**: `massar`, Dart SDK `^3.6.2`, Flutter with Material Design.
- **Pattern**: Clean-architecture-inspired layering — `core` (cross-cutting concerns) / `presentation` (UI) / `route` (navigation) / `widget` (shared components) — with **BLoC** for state management and **GetIt** for dependency injection/service location.
- **State management**: `flutter_bloc` + `equatable`. Each feature that has real logic gets its own Bloc (events → states); simple local UI state (e.g. tab index) may use plain `StatefulWidget`/`setState`.
- **Networking**: `dio`, configured centrally in `lib/app/core/di.dart` and wrapped by `DioService` (`lib/app/core/network/dio_service.dart`) which exposes `get/post/put/delete`. Requests that need auth pass `requiresAuth: true` in `Options.extra`; an interceptor attaches `Authorization: Bearer <token>` from secure storage when that flag is set.
- **Persistence**: `flutter_secure_storage`, wrapped by a `SecureStorage` singleton (`lib/app/core/secure_storage/secure_storage.dart`) storing two keys: `token` and `is_logged_in`.
- **Connectivity**: `connectivity_plus` + `internet_connection_checker`, exposed via a `NetworkInfo` abstraction (registered in DI, not yet consumed by any screen).
- **Maps**: `google_maps_flutter`.
- **Responsive layout**: `sizer`, with a 375×812 design reference.
- **Routing**: named routes declared as string constants (`lib/app/route/app_routes.dart`) and resolved in `lib/app/route/routes_generator.dart` via a `switch` on `RouteSettings.name`, using `MaterialPageRoute` (plus a custom `CurtainSlideRoute` for the login screen's slide-in presentation).

### Layer responsibilities

| Layer | Responsibility |
|---|---|
| `core/di.dart` | Registers Dio instance, `DioService`, `NetworkInfo`, `SecureStorage`, blocs/repositories with GetIt |
| `core/network/` | HTTP client wrapper, error translation, connectivity check |
| `core/secure_storage/` | Token/session flag persistence |
| `core/resource/` | Theme, colors, fonts, text styles, responsive sizing, Bloc observer |
| `core/bloc/` | App-wide `AppBloc` (auth/session state) |
| `presentation/*` | Screens, each typically owning its own `bloc/`, `model/`, `view/`, `widget/` subfolders |
| `route/` | Route table and generator |
| `widget/` | Shared, screen-agnostic widgets (buttons, inputs, transitions) |

## 4. Laravel Architecture

- **Framework**: Laravel `^13.0`, PHP `^8.3`, MySQL.
- **API auth**: Laravel Sanctum `^4.3` (personal access tokens, bearer-token style, not SPA cookie mode).
- **Admin auth**: Laravel's default session guard (`web`), gated by a `role === 'admin'` check.
- **Social auth**: Laravel Socialite with Google and Facebook drivers, used in **stateless** mode (suited to mobile clients).
- **Pattern**: Standard Laravel MVC — `Controllers` → `Models` (Eloquent) → Blade views for admin only; the API returns JSON via a shared `ApiResponse` trait envelope (see §11 Response Format).
- Two parallel controller trees exist over the same models:
  - `app/Http/Controllers/Api/*` — JSON API for the Flutter client (and any future client).
  - `app/Http/Controllers/Admin/*` — server-rendered Blade CRUD for the operations team.

## 5. Folder Structure

```
massar_workspace/
├── docs/                              # Documentation (this file and siblings)
├── massar/                            # Flutter client
│   └── lib/app/
│       ├── core/
│       │   ├── di.dart
│       │   ├── bloc/app_bloc.dart
│       │   ├── network/               # dio_service.dart, network.dart, local_host.dart
│       │   ├── secure_storage/
│       │   └── resource/
│       ├── presentation/
│       │   ├── splash_screen/
│       │   ├── login_screen/
│       │   ├── home_screen/
│       │   └── pages/
│       │       ├── home_page/         # bloc, model, view, widget
│       │       ├── profile_page/
│       │       ├── favorite_page/
│       │       ├── search_page/
│       │       └── map_page/
│       ├── route/
│       └── widget/
└── massar_backend/                    # Laravel API + admin dashboard
    ├── app/
    │   ├── Http/
    │   │   ├── Controllers/{Api,Admin}/
    │   │   ├── Middleware/            # AdminMiddleware, ApiRateLimiting, SanitizeInput
    │   │   ├── Requests/              # Store{Province,Place,Offer,Rating}Request
    │   │   └── Resources/
    │   ├── Models/                    # User, Province, Place, Rating, Offer, Favorite
    │   ├── Traits/ApiResponse.php
    │   └── Providers/
    ├── database/
    │   ├── migrations/
    │   └── seeders/                   # AdminSeeder, DatabaseSeeder
    ├── routes/{api.php,web.php,console.php}
    └── resources/views/admin/         # Blade CRUD + dashboard + login
```

## 6. Database Schema

| Table | Columns | Constraints / Notes |
|---|---|---|
| `users` | `id`, `name`, `email`, `email_verified_at`, `password`, `provider`, `provider_id`, `profile_image`, `role` (default `user`), `remember_token`, timestamps | `name` unique, `email` unique, `role` indexed |
| `password_reset_tokens` | `email` (PK), `token`, `created_at` | Not yet used by any endpoint |
| `sessions` | `id`, `user_id` (FK→users), `ip_address`, `user_agent`, `payload`, `last_activity` | `user_id`, `last_activity` indexed |
| `personal_access_tokens` | Sanctum standard columns | `token` unique/hashed, `expires_at` indexed |
| `provinces` | `id`, `name`, `image`, `description`, timestamps | |
| `places` | `id`, `name`, `type` (`enum: restaurant\|hotel`), `description`, `images` (json), `min_price`, `max_price` (decimal 10,2), `opening_time`, `closing_time` (time), `rating` (decimal 3,2, default 0), `province_id`, timestamps | `province_id` FK → `provinces.id`, cascade delete; `rating` denormalized, recalculated on rating events |
| `ratings` | `id`, `user_id`, `place_id`, `rating` (tinyint 1–5), timestamps | FKs cascade delete; **unique(user_id, place_id)** — one rating per user per place |
| `favorites` | `id`, `user_id`, `place_id`, timestamps | FKs cascade delete; **unique(user_id, place_id)** |
| `offers` | `id`, `title`, `description`, `image`, `discount` (decimal 5,2), `price` (decimal 10,2), `province_id` (nullable), `place_id` (nullable), timestamps | FKs cascade delete; app-level rule: exactly one of `province_id`/`place_id` must be set (enforced in validation only, **no DB check constraint**) |
| `cache`, `jobs` | Laravel framework defaults | |

## 7. Models

| Model | Table | Fillable | Casts |
|---|---|---|---|
| `User` | users | name, email, password, provider, provider_id, profile_image, role | `email_verified_at → datetime`, `password → hashed` |
| `Province` | provinces | name, image, description | — |
| `Place` | places | name, type, description, images, min_price, max_price, opening_time, closing_time, province_id | `images → array`, `min_price/max_price/rating → decimal:2`, `opening_time/closing_time → datetime:H:i` |
| `Rating` | ratings | user_id, place_id, rating | — |
| `Offer` | offers | title, description, image, discount, price, province_id, place_id | `discount/price → decimal:2` |
| `Favorite` | favorites | user_id, place_id | — |

## 8. Relationships

```
User        1───* Rating
User        1───* Favorite
Province    1───* Place
Province    1───* Offer                (when offer.place_id is null)
Place       1───* Rating
Place       1───* Favorite
Place       1───* Offer                (when offer.place_id is set)
Place       *───1 Province
Rating      *───1 User, *───1 Place
Favorite    *───1 User, *───1 Place
Offer       *───1 Province (nullable), *───1 Place (nullable — exactly one must be set)
```

Model-level helpers: `User::hasRatedPlace()`, `User::hasFavoritedPlace()`; `Province::restaurants()`/`hotels()` (type-scoped `hasMany`); `Place::isRestaurant()`/`isHotel()`, `Place::updateRating()`; `Offer::isProvinceOffer()`/`isPlaceOffer()`.

**Model events**: `Rating` created/updated/deleted → triggers `Place::updateRating()` on the related place, which recalculates `places.rating` as the average of all its ratings.

## 9. API Documentation

Base path: `/api`. All responses use the envelope described in §14. Authenticated routes require header `Authorization: Bearer <token>` (Sanctum).

### Auth
| Method | Path | Auth | Body | Notes |
|---|---|---|---|---|
| POST | `/auth/register` | none | name, email, password, password_confirmation | Returns user + token |
| POST | `/auth/login` | none | email, password | Returns user + token |
| POST | `/auth/guest` | none | device_id | ⚠ **Currently broken** — queries a `device_id` column that does not exist anywhere in the `users` schema; every call throws a database error. See [API_AUDIT.md](API_AUDIT.md) §4 for full detail and an open product question about whether this endpoint is even needed under the confirmed Guest Mode rule. Do not build Flutter integration against this until it's resolved. |
| GET | `/auth/google` | none | — | Redirects to Google OAuth |
| GET | `/auth/google/callback` | none | — | Creates/updates user, returns token |
| GET | `/auth/facebook` | none | — | Redirects to Facebook OAuth |
| GET | `/auth/facebook/callback` | none | — | Creates/updates user, returns token |
| GET | `/auth/profile` | sanctum | — | Current user |
| PUT | `/auth/profile` | sanctum | name, email | Update profile |
| POST | `/auth/change-password` | sanctum | current_password, password, password_confirmation | |
| POST | `/auth/logout` | sanctum | — | Revokes current token |

### Provinces
| Method | Path | Auth | Notes |
|---|---|---|---|
| GET | `/provinces` | none | List all (⚠ currently unpaginated) |
| GET | `/provinces/{id}` | **auth:sanctum in practice** (⚠ bug) | Intended to be public, and a "public" declaration for it exists in `routes/api.php` — but a duplicate `auth:sanctum`-protected declaration (via `Route::apiResource`) is registered earlier in the file and wins the route match every time due to how Laravel resolves routes with different parameter names for the same URL shape. Verified live: unauthenticated requests get 401. See [API_AUDIT.md](API_AUDIT.md) §0.1 and §3 for full detail. Response shape is also non-standard: `{province, places, offers}` rather than a flat resource. |
| POST | `/provinces` | sanctum | Create (multipart, `image` required) |
| PUT | `/provinces/{id}` | sanctum | Update |
| DELETE | `/provinces/{id}` | sanctum | Delete |

### Places
| Method | Path | Auth | Notes |
|---|---|---|---|
| GET | `/places` | none | Filters: `province_id`, `type`, `min_rating`; paginated (15/page). Price fields masked for unauthenticated requests — see §10 Guest Mode & Price Visibility Rules |
| GET | `/places/{id}` | **none (optional)** | Detail + province, ratings+users, offers. ⚠ Currently incorrectly requires `auth:sanctum` in code — must become public-with-optional-auth per Guest Mode rules (§10); price fields masked when unauthenticated |
| POST | `/places` | sanctum | Create (multipart, multiple `images[]`) |
| PUT | `/places/{id}` | sanctum | Update |
| DELETE | `/places/{id}` | sanctum | Delete |

### Offers
| Method | Path | Auth | Notes |
|---|---|---|---|
| GET | `/offers` | none | Filters: `province_id`, `place_id`; paginated (15/page). `price` field masked for unauthenticated requests — see §10 Guest Mode & Price Visibility Rules; `discount` visibility for guests is an open question, not yet confirmed. **This is the only offers endpoint that is actually routed.** |
| POST/GET/PUT/DELETE | `/offers` / `/offers/{id}` | — | ⚠ **Corrected**: `OfferController::store/show/update/destroy` are fully implemented but **none of them are routed** — there is currently no way to create, view individually, update, or delete an offer through the API at all (Admin dashboard covers this instead). A prior version of this table incorrectly listed `POST /offers` as routed with `sanctum` auth — it is not. See [API_AUDIT.md](API_AUDIT.md) §1 (Offers) and §2 for the full disposition and the open question of whether these should be routed (with an admin-role check added) or removed as dead code. |

### Ratings (all require `auth:sanctum`)
| Method | Path | Notes |
|---|---|---|
| POST | `/ratings` | Upsert — creates or updates the caller's rating for `place_id` |
| PUT | `/ratings/{id}` | Update own rating |
| DELETE | `/ratings/{id}` | ⚠ Currently broken — missing `$request` parameter in controller, throws on every call. See [CURRENT_STATUS.md](CURRENT_STATUS.md). |
| GET | *(unrouted)* `userRatings` | ⚠ **Corrected**: confirmed **not routed under any path** (previously listed as "likely `/api/ratings/mine`, confirm before use" — that was a guess; the audit confirms no route exists at all). See [API_AUDIT.md](API_AUDIT.md) §2. |
| GET | *(unrouted)* `placeRatings` | ⚠ **Corrected**: confirmed **not routed under any path**. Per the Guest Mode rule, viewing a place's ratings is browsing and must not require auth once routed. See [API_AUDIT.md](API_AUDIT.md) §2. |

### Favorites (all require `auth:sanctum`)
| Method | Path | Notes |
|---|---|---|
| GET | `/favorites` | Caller's favorites, custom pagination shape |
| POST | `/favorites` | Add a place (409 if already favorited) |
| DELETE | `/favorites/{id}` | `{id}` is the `place_id` |
| GET | `/favorites/check/{placeId}` | Implemented, **not routed** |
| POST | `/favorites/toggle/{placeId}` | Implemented, **not routed** |

### Search (must be public per Guest Mode rules)
| Method | Path | Notes |
|---|---|---|
| GET | `/search` | Query/type/province/rating/price filters + sorting over places. ⚠ Currently incorrectly requires `auth:sanctum` in code — Smart Search must be usable by guests per §10 Guest Mode & Price Visibility Rules; individual results still mask price fields when unauthenticated |
| GET | `/search/provinces` | Implemented, **not routed**; must also be public once routed |
| GET | `/search/offers` | Implemented, **not routed**; must also be public once routed |
| GET | `/search/top-rated` | Implemented, **not routed**; must also be public once routed |
| GET | `/search/popular-provinces` | Implemented, **not routed**; must also be public once routed |

> Before building client features against any "implemented but not routed" endpoint above, add the route and confirm the exact path/name in `routes/api.php` — do not assume the path shown here is final. See [AI_RULES.md](AI_RULES.md) — never invent or duplicate APIs.

### Admin (session guard, `/admin/*`, prefix requires `role=admin`)
Standard resource CRUD (`index/create/store/edit/update/destroy`) for `provinces`, `places`, `offers`; `index/edit/update` only for `users`; `index` only for `ratings`. Plus `GET/POST /login`, `POST /logout`.

## 10. Authentication Flow

**Backend** (source of truth):
1. `POST /api/auth/register` or `/login` or `/guest` → returns `{ user, token }`. Token is a Sanctum personal access token.
2. Client sends `Authorization: Bearer <token>` on every request that needs identity.
3. `POST /api/auth/logout` revokes the token used in the request.
4. Admin dashboard is separate: `POST /login` (web, session-based) requires `role === 'admin'`; unauthenticated/non-admin access to `/admin/*` is rejected by `AdminMiddleware`.

**Flutter client** (implemented 2026-07-24, Milestone 2 — see [CHANGELOG.md](CHANGELOG.md) for the full change list):
1. On launch, `AppBloc` checks `SecureStorage.getLoggedIn()` and emits `IsLoggedIn`/`IsNotLoggedIn`. Both `HomePage`'s AppBar and `ProfilePage` are `BlocBuilder<AppBloc, AppState>`-driven, so they react to this immediately with no extra wiring.
2. `LoginScreen` calls `AuthRepository.login(email, password)` → `AuthService` → `DioService.post('/api/auth/login', ...)`. On success it stores **both** the token (`SecureStorage.setToken()`) and the authenticated user, serialized from the new `AuthUser` model (`SecureStorage.setUser()`), sets `is_logged_in = true`, dispatches `LoginRequested()` on `AppBloc`, and pops back to the screen that presented the login prompt — which then reactively shows the logged-in state via the same `BlocBuilder`.
3. `DioService` attaches the stored token as `Authorization: Bearer <token>` to any request made with `requiresAuth: true` — this now works for `GET`/`POST`/`PUT`/`DELETE` (previously only `GET`/`POST` supported the flag).
4. Logout dispatches `LogoutRequested()` on `AppBloc`, which calls `AuthRepository.logout()` → `POST /api/auth/logout` (best-effort — a failed network call doesn't block clearing the local session) and then `SecureStorage.logout()`, which clears the token, cached user, and login flag together.

**Models added**: `AuthUser` (`lib/app/core/auth/auth_user.dart`) — `id`, `name`, `email`, `provider`, `profileImage`, with `fromJson`/`toJson`, matching the `user` object already present in the login response. `AuthService`/`AuthRepository` (`lib/app/core/auth/`) follow the same repository-over-service pattern already used for offers (`OfferService`/`OfferRepository`) — no new architectural layer was introduced.

**Verified** (see [CHANGELOG.md](CHANGELOG.md) 2026-07-24 for full detail): token attachment to authenticated requests, restart-persistence (a fresh `AppBloc` resolves straight to `IsLoggedIn` from storage), and logout clearing all three storage keys were all confirmed via a live on-device integration test against a local backend. A second on-device run was blocked by a local VPN/emulator networking issue unrelated to the code; per project owner decision, a clean confirmed-passing on-device run is deferred until the backend is deployed and reachable over HTTPS (see [PRODUCTION_AUDIT.md](PRODUCTION_AUDIT.md)).

### Guest Mode & Price Visibility Rules

> **Confirmed business rule — see [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3 for the user-facing explanation. Do not alter this logic without explicit approval.**

Massar is guest-first: an unauthenticated user must be able to browse provinces, places (restaurants and hotels), offers, images, opening hours, ratings, map locations, and Search with full functionality and zero login prompts. Authentication is reserved for exactly two categories of restriction:

1. **Hidden data**: actual prices (`places.min_price`/`max_price`, `offers.price`) must not be present in API responses served to unauthenticated requests. The client shows a "Sign In to View Price" placeholder wherever a price would render.
2. **Restricted actions**: adding/removing a Favorite, submitting a Rating, editing Profile, and changing Password all require an authenticated user.

**Current implementation gap** (must be corrected, not treated as acceptable): today, `GET /api/places/{id}` and all `/api/search*` endpoints require `auth:sanctum`, which is incompatible with this rule — guests must be able to reach place detail and Search without a token. This must change to public access with **optional** authentication: the request may or may not carry a valid bearer token, and the controller must handle both cases rather than rejecting the unauthenticated one.

**Required approach** (for implementation, once approved): routes that must serve both guests and authenticated users should not use the blocking `auth:sanctum` middleware. Instead, the controller resolves the user optionally (e.g. via the `sanctum` guard directly — `$request->user('sanctum')` — which returns `null` for an unauthenticated request instead of aborting) and:
- Includes real `min_price`/`max_price`/`price` values when a valid user is resolved.
- Omits those fields (or returns them as `null`) when no user is resolved.

This masking must be applied consistently at **every** response path that can surface a place or offer — list endpoints, detail endpoints, search results, and nested places/offers inside a province's detail response — not just one entry point. A single shared resource/transformer (e.g. a `PlaceResource`/`OfferResource`) is the right place to centralize this logic once implemented, rather than repeating the auth check in every controller method.

**Open product question — do not assume, confirm before implementing**: it is unconfirmed whether an offer's `discount` percentage should remain visible to guests (as a marketing teaser) while only the concrete `price` is hidden, or whether `discount` should be masked too. The rule as given only names "actual prices" — treat `discount` as visible-to-guests by default (it isn't itself a price) but this must be confirmed with the user before implementation, per [AI_RULES.md](AI_RULES.md) rule 23 ("never assume business logic").

**Client responsibility**: the Flutter app treats the *absence* of a price field in an API response as the signal to render the "Sign In to View Price" placeholder — it must not independently infer or hide a price value it already received, since the value should never be sent to an unauthenticated client in the first place (server-side masking is the enforcement point, not client-side hiding — see §18 Security Rules). On tapping the placeholder, or any other restricted action, the client follows the sign-in-then-resume pattern from [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3: show a prompt → navigate to Login → on success, return to the originating screen and automatically complete the original action.

## 11. Admin Dashboard

- URL root: `/admin` (session-authenticated, `role=admin`).
- Login at `/login`; seeded default admin exists via `AdminSeeder` — **must be rotated per environment**, never left at seeded value outside local dev (see §16 Security Rules).
- Dashboard home (`DashboardController@index`): counts of users/offers/places/provinces/ratings/favorites, plus 5 most recent users and offers.
- Full CRUD for Provinces, Places (multi-image upload, stored as JSON array of paths), Offers (province/place exclusivity enforced in the form request/validation).
- Users: list + edit (name, role) only — no delete.
- Ratings: read-only list.

## 12. Localization

- No localization framework is currently integrated (no `flutter_localizations`/ARB files).
- UI strings are hardcoded and inconsistently mixed English/Arabic (error fallback strings are Arabic; most UI labels are English).
- **Convention going forward**: any new user-facing string must NOT be hardcoded directly in widget `Text()` calls once localization is introduced — route through a central strings/ARB lookup. Until localization is formally added (see Development Plan), keep new strings colocated and easy to find (e.g. a single `strings.dart` per screen) rather than scattering literals, to ease the eventual migration.

## 13. Image Storage

- **Backend**: uploaded images (province `image`, place `images[]`, offer `image`) are stored via Laravel's `Storage::disk('public')`, physically under `storage/app/public/...`, exposed publicly through the `public/storage` symlink. Admin controllers delete the old file(s) from disk when an image is replaced or the parent record is deleted.
- `places.images` is a JSON array of storage paths; the `Place` model casts it to a PHP array and has a defensive accessor to handle already-decoded values.
- **Flutter**: images are rendered directly from the URL returned by the API (typically `NetworkImage`/`Image.network`); no client-side caching layer is currently configured beyond Flutter's default image cache.
- **Convention**: never store images outside `storage/app/public` (so the public symlink and cleanup-on-delete logic keep working), and always delete the old file when replacing an image in an update flow — this is the existing pattern in the Admin controllers and should be matched by any new upload endpoint.

## 14. Coding Conventions

**Laravel**
- Controllers are thin; validation is currently done inline (`Validator::make()` in API controllers, `$request->validate()` in Admin controllers) rather than via the `Http/Requests` classes that already exist but are unused — see Development Plan for the decision to standardize on Form Requests.
- Business logic that touches more than one model (e.g. rating aggregation) lives in the Model via event hooks (`Place::updateRating()`), not scattered across controllers.
- All API JSON responses go through the `ApiResponse` trait (`success()`/`error()` style helpers) — new endpoints must use it too, not ad-hoc `response()->json()`.

**Flutter**
- One feature = one folder under `presentation/pages/<feature>/` with `bloc/`, `model/`, `view/`, `widget/` subfolders, mirroring the existing `home_page/` structure.
- Network access always goes through `DioService`, never a raw `Dio()` call from a screen/bloc.
- Blocs use `flutter_bloc`'s `on<Event>((event, emit) => ...)` handler style with `equatable` states/events — no direct `StreamController` usage.
- Secrets/config never hardcoded per-screen; base URLs live in `core/network/local_host.dart` (currently environment-switched by `kDebugMode` — see known issue in Security Rules about the hardcoded release IP).

## 15. Naming Conventions

| Context | Convention | Example |
|---|---|---|
| Laravel table names | snake_case, plural | `places`, `password_reset_tokens` |
| Laravel model names | PascalCase, singular | `Place`, `Rating` |
| Laravel columns | snake_case | `province_id`, `min_price` |
| Laravel routes (API) | kebab/snake path segments under `/api/...` | `/api/change-password` |
| Laravel controller methods | REST-ish verbs | `index`, `show`, `store`, `update`, `destroy`, plus descriptive extras (`toggleFavorite`, `topRatedPlaces`) |
| Dart files | snake_case | `home_page_bloc.dart` |
| Dart classes | PascalCase | `HomePageBloc`, `OfferModel` |
| Dart Bloc events/states | PascalCase, event ends in verb/`Event`, state describes phase | `LoadOffersEvent`, `HomePageLoading` |
| Dart variables/methods | camelCase | `getOffers()`, `isLoggedIn` |

Keep new code consistent with these existing patterns; do not introduce a competing convention (e.g. camelCase DB columns, or `Cubit`-only screens) without updating this document first (see AI_RULES.md).

## 16. Response Format

Standard API envelope (via the `ApiResponse` trait), used by most endpoints:

```json
{
  "status": true,
  "message": "Offers retrieved successfully",
  "data": { }
}
```

- `status`: boolean, `true` for success, `false` for failure.
- `message`: human-readable summary.
- `data`: payload — object, array, or `null`.

**Known deviation**: `FavoriteController@index` and `SearchController@index` currently return a bespoke `{ data, pagination, ... }` shape instead of the standard envelope. New endpoints must use the standard envelope; fixing the existing deviations is tracked in the Development Plan rather than done silently, since the Flutter client may already depend on the current shape.

Paginated endpoints (Laravel's default paginator, where used) include `current_page`, `last_page`, `per_page`, `total` alongside `data`.

**Guest-mode field visibility**: for place and offer payloads specifically, `min_price`/`max_price` (places) and `price` (offers) are conditionally present depending on whether the request is authenticated — see §10 Guest Mode & Price Visibility Rules. This is the one place where the response shape intentionally varies by auth state; no other field on any resource should vary this way.

## 17. Error Handling

**Backend**
- Validation failures: HTTP 422 with `{ status: false, message, errors: {field: [messages]} }` (Laravel's default validator error shape, wrapped where controllers use it consistently).
- Auth failures: HTTP 401 (missing/invalid token) or 403 (authenticated but not authorized, e.g. non-admin hitting `/admin`).
- Not found: HTTP 404.
- Server errors: HTTP 500; `APP_DEBUG` must be `false` outside local dev so stack traces are never returned to clients.
- Business-rule violations (e.g. duplicate favorite, offer with both province_id and place_id) return 409/422 with a descriptive `message` — follow this existing pattern for new business rules rather than a bare 400.

**Flutter**
- `DioService` catches `DioException`, extracts `response.data['message']` when present, otherwise falls back to a generic Arabic string, and re-throws as a plain `Exception(String)`.
- Blocs catch that `Exception` and emit an `*Error` state carrying the message string.
- UI displays the message in-place (e.g. centered `Text`); there is currently no retry affordance or distinction between "no internet" and "server error" — the `NetworkInfo` check exists but is unused (tracked as a gap in Development Plan).
- **Convention for new code**: do not swallow the original exception type; where feasible, propagate enough information (e.g. a status code or an enum of error kind) so the UI layer can decide between "retry", "show message", or "redirect to login" (e.g. on 401).

## 18. Security Rules

These are current rules to follow going forward; several are also violated by existing code and tracked as fixes in the Development Plan — do not use "the existing code does it" as justification for new violations.

1. **Never commit `.env` or any file containing real credentials.** Only `.env.example` (with placeholder values) belongs in version control.
2. **`APP_DEBUG` must be `false`** outside local development.
3. **No diagnostic/debug scripts in the public webroot** (e.g. `diagnostic.php`) without authentication.
4. **Admin and seeded credentials must be rotated per environment** — never rely on seeder defaults outside local dev.
5. **All write endpoints that should be admin-only must check `role === 'admin'`**, not just `auth:sanctum` — verify this explicitly for any new or modified endpoint; do not assume "authenticated" means "authorized."
6. **Passwords**: hashed via Laravel's `hashed` cast (bcrypt/argon2 under the hood); minimum length and complexity rules should be tightened over the current `min:6` baseline for any new registration/password-change flow.
7. **Never log tokens, passwords, or full request/response bodies** in Flutter (`print()`) or Laravel logs in a shipped build; gate verbose logging behind debug-only builds.
8. **Production traffic must use HTTPS.** The current hardcoded release-mode HTTP base URL is a known gap, not a pattern to replicate.
9. **API keys (Google Maps, OAuth client secrets, etc.) must not be hardcoded in committed source** — use platform-appropriate secret injection (Gradle properties, `.xcconfig`, CI secrets), and restrict keys by package name/SHA-1/bundle ID where the provider supports it.
10. **Rate limiting** must be applied to all public and auth endpoints (`ApiRateLimiting` middleware) with limits appropriate to sensitivity (login/password endpoints stricter than public reads).
11. **Input sanitization** (`SanitizeInput` middleware) applies to the API group; any new web-facing (admin) input path must get equivalent treatment even though it isn't in that middleware group today.
12. **Ownership checks**: any endpoint that mutates a user-owned resource (rating, favorite, profile) must verify the record belongs to the authenticated user before acting on it — follow the existing pattern in `FavoriteController`, and fix the currently-broken check in `RatingController::destroy`.
13. **Price masking must be enforced server-side, not just hidden in the UI.** Per §10 Guest Mode & Price Visibility Rules, `min_price`/`max_price`/`price` must never be included in an API response served to an unauthenticated request — a guest inspecting raw network traffic must not be able to see a price the UI is hiding. Client-side hiding alone is not compliant with this rule.
14. **Browsing endpoints must never require authentication.** Per the Guest Mode business rule, provinces, places (including detail), offers, images, opening hours, ratings (viewing), map data, and Search must all be reachable by an unauthenticated request. Adding `auth:sanctum` (or any auth requirement) to a browsing endpoint is a business-rule violation, not a neutral security hardening choice — do not do it without explicit approval, and fix the two endpoints currently in violation (`GET /api/places/{id}`, `/api/search*`).

## 19. Project Dependencies

**Flutter (`massar/pubspec.yaml`)**
| Package | Version | Purpose |
|---|---|---|
| flutter_bloc | ^9.1.1 | State management |
| equatable | ^2.0.7 | Value equality for states/events |
| sizer | ^3.1.3 | Responsive layout |
| flutter_secure_storage | ^9.2.4 | Encrypted local storage (token, login flag) |
| get_it | ^8.2.0 | Dependency injection |
| google_maps_flutter | ^2.6.0 | Map screen |
| connectivity_plus | ^5.0.2 | Network type detection |
| internet_connection_checker | ^1.0.0+1 | Actual internet reachability check |
| dio | ^5.9.0 | HTTP client |
| cupertino_icons | ^1.0.8 | iOS-style icons |
| flutter_lints (dev) | ^5.0.0 | Lint rules |
| integration_test (dev) | sdk: flutter | On-device integration testing — added Milestone 2 for `integration_test/auth_flow_test.dart` |

**Laravel (`massar_backend/composer.json`)**
| Package | Version | Purpose |
|---|---|---|
| laravel/framework | ^13.0 | Framework |
| laravel/sanctum | ^4.3 | API token authentication |
| socialiteproviders/google | ^4.1 | Google OAuth |
| socialiteproviders/facebook | ^4.1 | Facebook OAuth |
| laravel/pint (dev) | — | Code style linting |
| mockery/mockery, phpunit/phpunit (dev) | ^12.5 | Testing |

---

*Maintained document — update alongside any architectural, schema, or API change. See [AI_RULES.md](AI_RULES.md) rule: "Update PROJECT_SPECIFICATION.md if architecture changes."*
