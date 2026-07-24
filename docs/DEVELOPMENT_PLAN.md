# Massar — Development Plan

> Milestones for remaining work, ordered **highest priority first**. Each milestone should be treated as a single unit of work per [AI_RULES.md](AI_RULES.md) ("never work on more than one feature at a time"). Do not start a milestone until the previous one is approved and [CURRENT_STATUS.md](CURRENT_STATUS.md) is updated.
>
> **2026-07-14 update**: a confirmed Guest Mode business rule (see [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3 and [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §10) has been folded into this plan as a new **Milestone 3**, inserted right after auth-wiring (since its sign-in-then-resume UX depends on real login existing). Everything that was Milestone 3 onward has shifted down by one number; no milestone's actual scope was removed, only reordered/annotated.

---

## Milestone 1 — Critical Bug & Security Cleanup

**Goal**: Eliminate the known correctness bug and the most severe security exposures before any further feature work.

**Description**: `RatingController::destroy()` currently crashes on every call due to a missing method parameter. Separately, the backend repo has a committed `.env` with real DB credentials, `APP_DEBUG=true`, and an unauthenticated `diagnostic.php` in the webroot. None of this requires new features — it's cleanup that de-risks everything built afterward.

**Backend tasks**:
- Add the missing `Request $request` parameter to `RatingController::destroy()` and verify the ownership check works.
- Remove `.env` from version control history awareness (at minimum stop tracking it going forward; rotate the exposed DB password out-of-band); confirm `.env.example` has no real secrets.
- Set `APP_DEBUG=false` for any non-local environment.
- Remove or auth-protect `diagnostic.php`.
- Rotate the seeded admin password (`AdminSeeder`) for any non-local environment.

**Flutter tasks**: None.

**Database changes**: None.

**APIs affected**: `DELETE /api/ratings/{id}` (fixed, not changed in shape).

**Dependencies**: None — this can start immediately.

**Estimated complexity**: Low.

**Testing checklist**:
- [ ] `DELETE /api/ratings/{id}` succeeds for the rating's owner and returns the standard success envelope.
- [ ] `DELETE /api/ratings/{id}` returns 403/404 (not a 500) for a non-owner.
- [ ] Confirm `/diagnostic.php` is unreachable (404 or 401) in a staging-like environment.
- [ ] Confirm `.env` is not present in the repository's tracked file list going forward.

**Expected result**: Rating deletion works; no plaintext secrets or debug endpoints are reachable outside local development.

---

## Milestone 2 — Wire Flutter Authentication to the Real API

**Goal**: Replace the mock local-only login with a real `POST /api/auth/login` (and register/guest) integration, so every auth-gated feature becomes reachable from the client, and lay the navigation groundwork the Guest Mode milestone (Milestone 3) depends on.

**Description**: This is the single highest-leverage fix in the whole project — favorites, ratings, profile, and search are all already implemented on the backend but unusable from the app because no real token is ever obtained. This milestone covers auth itself, **plus** a reusable "interrupt → login → resume" navigation mechanism, because Milestone 3's guest-gating pattern needs real auth infrastructure to resume into.

**Backend tasks**: None (endpoints already exist) — only verify `POST /api/auth/login`, `/register`, `/guest`, `/logout` behave as documented in [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §9.

**Flutter tasks**:
- Add an `AuthRepository` (or equivalent) that calls `DioService.post('/auth/login', ...)` and `/auth/register`, `/auth/guest`.
- On success, store the returned token via `SecureStorage.setToken()` and set `is_logged_in = true`.
- Update `LoginScreen` to call this repository instead of directly flipping the local flag; show a loading state and surface validation errors (wrong password, duplicate email, etc.) from the API response.
- Fix `SplashScreen` to actually branch navigation on `IsLoggedIn` vs `IsNotLoggedIn` instead of always going to `/home` (in both cases the destination is likely still Home, since browsing is anonymous-friendly per [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3 — but the two states should be a deliberate choice, not an accident).
- Implement logout: call `POST /api/auth/logout`, then clear **both** `token` and `is_logged_in` from secure storage (fixes the current partial-logout bug).
- Add `requiresAuth` support to `DioService.put()` and `.delete()` (currently only `get`/`post` support it) so authenticated writes are possible at all.
- Decide and implement guest-login entry point (e.g. "Continue as guest" on the login screen) per [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3.
- Build a reusable **login-and-resume navigation helper** (e.g. push Login as a route that accepts a "on success" callback, or a result-returning navigation call): given an action to perform, if the user isn't logged in, show a prompt, navigate to Login, and on success invoke the original action and return to the calling screen. This is generic infrastructure, not tied to any one feature — Milestone 3 (Guest Mode gating) and later Milestones 4–5 (Favorites, Ratings) and 8 (Profile) all consume it rather than reimplementing their own version.

**Database changes**: None.

**APIs affected**: `POST /api/auth/login`, `/register`, `/guest`, `/logout`.

**Dependencies**: Milestone 1 (don't build on top of a backend with known crash bugs in the same controller family).

**Estimated complexity**: Medium.

**Testing checklist**:
- [ ] Login with valid credentials stores a token and unlocks an auth-gated screen (e.g. Profile shows real state).
- [ ] Login with invalid credentials shows a real error message from the API, not a generic string.
- [ ] Register flow creates an account and logs the user in.
- [ ] Guest login works without email/password.
- [ ] Logout clears the token; a subsequent auth-gated request is correctly rejected/redirected.
- [ ] App restart after login preserves the session (token survives process restart via secure storage).
- [ ] `PUT`/`DELETE` requests with `requiresAuth: true` correctly attach the bearer token.
- [ ] The login-and-resume helper: triggering it from a screen, completing login, lands back on the same screen with the original action completed.

**Expected result**: A user can register, log in (or continue as guest), and log out for real; the token is correctly attached to every subsequent authenticated request; a reusable resume-after-login mechanism exists for later milestones to use.

---

## Milestone 3 — Guest Mode Access & Price Visibility Enforcement

**Goal**: Make the confirmed Guest Mode business rule real: guests can browse everything except actual prices, and every restricted action (Favorite, Rate, Edit Profile, Change Password, viewing a price) funnels a guest through sign-in-then-resume instead of a dead end.

**Description**: New business rule (see [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) §3, [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §10). Two backend endpoints currently violate it outright (`GET /api/places/{id}` and `/api/search*` wrongly require `auth:sanctum`), and price fields are not currently masked anywhere for unauthenticated requests (moot today since nothing is genuinely unauthenticated in the shipped app, but this must be correct once Milestone 2 makes real sessions possible). This milestone is what makes "browse freely, sign in only for prices and personal actions" actually true end-to-end.

**Backend tasks**:
- Remove the `auth:sanctum` requirement from `GET /api/places/{id}`, making it public (matching `index`).
- Remove the `auth:sanctum` requirement from `GET /api/search` and, once routed, its variants (`/search/provinces`, `/search/offers`, `/search/top-rated`, `/search/popular-provinces`) — make all public.
- Add an optional-auth resolution approach (e.g. `$request->user('sanctum')`, which returns `null` for a guest instead of aborting) usable by any controller that needs to know "is this a guest or a real user" without blocking the request either way.
- Centralize price masking in the place/offer JSON output (a shared resource/transformer is preferred over repeating the check per controller — see [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §10 for the required approach): `min_price`/`max_price` (places) and `price` (offers) present only when the resolved user is non-null; omitted/`null` otherwise.
- Apply this masking at **every** response path that can surface a place or offer: places index/show, offers index, search results, and provinces' nested places/offers in `ProvinceController@show`.
- **Confirm with the user before implementing**: whether `offers.discount` should also be masked for guests, or remain visible as a teaser (current assumption: visible — see the open question flagged in [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §10).

**Flutter tasks**:
- Wherever a price is rendered (offer cards, place detail once built in Milestone 7, search results), branch on whether the API returned a price value: if null/absent (guest), show a "Sign In to View Price" affordance that triggers the Milestone 2 login-and-resume helper; if present (authenticated), show the real price.
- Apply the login-and-resume helper (built in Milestone 2) to: the favorite action, rating submission, Edit Profile, Change Password, and the price placeholder itself.
- Update the already-shipped Offers tab (currently shows price unconditionally to everyone, since there's no real auth distinction today) to respect this rule now that a real guest/authenticated distinction exists.

**Database changes**: None (existing price columns are reused; masking happens in the response layer, not storage).

**APIs affected**: `GET /api/places/{id}` (auth requirement removed — client-visible change: this now succeeds without a token), `GET /api/search` + variants (auth requirement removed), and response payloads for places/offers gain auth-dependent field presence for price fields (affects `GET /api/places`, `/api/places/{id}`, `/api/offers`, `/api/provinces/{id}`, `/api/search*`). This is a **breaking change for the already-shipped Offers screen**, which must be updated in the same piece of work, not left showing raw `null` where a price used to be.

**Dependencies**: Milestone 2 (needs real login to exist so "sign in" is a real destination, and needs the login-and-resume helper built there).

**Estimated complexity**: Medium-High (touches every place/offer response path plus a new cross-cutting Flutter UX pattern, and requires care not to regress the one feature that already ships).

**Testing checklist**:
- [ ] Unauthenticated `GET /api/places/{id}` returns 200 (not 401) with price fields null/absent.
- [ ] Unauthenticated `GET /api/search` (and routed variants) returns 200 with results, prices masked.
- [ ] Authenticated requests to the same endpoints return real price values.
- [ ] Flutter renders "Sign In to View Price" for guests and real prices for logged-in users on every screen that shows price (Offers is the one that exists today; extend to Place Detail/Search as they ship).
- [ ] Tapping a restricted action as a guest (favorite, rate, edit profile, change password, price placeholder) shows a login prompt and, after successful login, returns to the same screen and completes the original action automatically.
- [ ] Browsing (provinces, places, offers, place detail, images, opening hours, ratings display, map, search) works fully with zero login for a guest, with no unexpected 401s anywhere.
- [ ] Regression check: the existing Offers tab still works correctly for both guest and authenticated states after this change.

**Expected result**: Guests get a complete, friction-free browsing experience with prices hidden behind a clear sign-in prompt; all restricted actions gracefully funnel guests to login and resume seamlessly afterward; the rule is enforced server-side, not just cosmetically in the UI.

---

## Milestone 4 — Favorites Feature (Flutter)

**Goal**: Implement the Favorites tab against the already-working backend favorites endpoints.

**Description**: The backend supports list/add/remove/check/toggle favorites; the Flutter Favorites tab is currently a static placeholder. `checkFavorite` and `toggleFavorite` are implemented on the backend but not yet routed — this milestone requires a small backend addition alongside the client work. Favoriting remains fully login-required (unlike browsing) per the Guest Mode rule — a guest reaches it via the sign-in-then-resume pattern built in Milestones 2–3, not a separate mechanism.

**Backend tasks**:
- Add routes for `GET /api/favorites/check/{placeId}` and `POST /api/favorites/toggle/{placeId}` in `routes/api.php` (methods already exist in `FavoriteController`).

**Flutter tasks**:
- Add a `Favorite`/`FavoritePlace` model (`fromJson`) matching the `Place` resource shape returned by `GET /api/favorites`.
- Add a `FavoriteBloc` (list, add, remove, toggle events/states) following the existing `HomePageBloc` pattern.
- Wire `FavoritePage` to fetch and display the user's favorites; add a favorite/unfavorite affordance (e.g. heart icon) on place cards wherever a place is shown (home offers, search results, province detail once built).
- Route the favorite action through the Milestone 2/3 login-and-resume helper for guests, rather than a bespoke prompt.

**Database changes**: None.

**APIs affected**: `GET/POST/DELETE /api/favorites`, `GET /api/favorites/check/{placeId}`, `POST /api/favorites/toggle/{placeId}` (newly routed).

**Dependencies**: Milestone 2 (auth) and Milestone 3 (guest-gate pattern).

**Estimated complexity**: Medium.

**Testing checklist**:
- [ ] Favoriting a place succeeds and appears in the Favorites tab.
- [ ] Duplicate favorite attempt is handled gracefully (backend returns 409; UI doesn't show a crash/raw error).
- [ ] Unfavoriting removes it from the list.
- [ ] Toggle endpoint reflects correct before/after state.
- [ ] Guest tapping favorite gets the sign-in-then-resume flow, not a dead-end message.

**Expected result**: Favorites tab is fully functional; users can build and manage a personal shortlist; guests are smoothly funneled into it rather than blocked.

---

## Milestone 5 — Ratings Feature (Flutter)

**Goal**: Let users rate places from the app and see aggregate ratings reflected immediately; let guests view ratings freely.

**Description**: Backend upsert/update/delete/list-by-user/list-by-place endpoints exist (destroy fixed in Milestone 1). No Flutter UI currently exposes rating (viewing or submitting) at all. Per Guest Mode rules, **viewing** ratings is pure browsing (no login needed) — only **submitting** a rating is restricted.

**Backend tasks**: Confirm the exact route names/paths for `userRatings` and `placeRatings` (likely `/api/ratings/mine` and `/api/places/{placeId}/ratings` — verify and document the real paths in [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) once confirmed, per the "never invent APIs" rule).

**Flutter tasks**:
- Add a `Rating` model and a `RatingBloc`/repository (submit rating, fetch place ratings, fetch own rating for a place).
- Add a ratings display (list + aggregate score) on the place detail screen, visible to guests with no gating.
- Add a rating-submission UI (star selector) that routes through the Milestone 2/3 login-and-resume helper when a guest attempts it.
- Reflect the place's aggregate `rating` (already returned by the backend, ungated) wherever a place is displayed.

**Database changes**: None.

**APIs affected**: `POST/PUT/DELETE /api/ratings`, rating list endpoints (paths to be confirmed).

**Dependencies**: Milestone 2 (auth) and Milestone 3 (guest-gate pattern for submission only — viewing needs neither); benefits from Milestone 7 (place detail screen) existing first, though a minimal version could ship earlier if needed.

**Estimated complexity**: Medium.

**Testing checklist**:
- [ ] A guest can view a place's ratings/aggregate score with no login prompt.
- [ ] Submitting a first rating for a place creates it; submitting again updates it (no duplicate).
- [ ] Place's displayed aggregate rating updates after a new rating is submitted.
- [ ] Deleting a rating succeeds and aggregate rating recalculates.
- [ ] A guest attempting to submit a rating gets the sign-in-then-resume flow, not a dead end.

**Expected result**: Anyone can see a place's ratings; only logged-in users can add their own, with guests smoothly funneled into login when they try.

---

## Milestone 6 — Search Feature (Flutter)

**Goal**: Implement the Search tab against the backend's search/filter/sort capability, fully available to guests.

**Description**: `SearchController@index` already supports keyword, type, province, rating, and price filtering with sorting. The Flutter Search tab is currently a static placeholder with a non-functional button. Per the Guest Mode rule, Smart Search is core browsing functionality — it must work with zero login, which Milestone 3 makes possible by removing the `auth:sanctum` requirement from these routes.

**Backend tasks**:
- Route `searchProvinces`, `searchOffers`, `topRatedPlaces`, `popularProvinces` in `routes/api.php` if the client work in this milestone needs them (at minimum route what's actually consumed — don't add unused routes speculatively). These should already be public as of Milestone 3.

**Flutter tasks**:
- Add search input + filter controls (type, province, rating, price range) and a sort selector.
- Add a `SearchBloc` and results list reusing existing place-card widgets where possible (don't duplicate the offers-tab card widget — extract a shared `PlaceCard`/`OfferCard` if not already reusable). Results must render with the price-masking behavior from Milestone 3 (guests see "Sign In to View Price" in results, same as everywhere else).
- Wire the search button and live/debounced query updates.
- Ensure the Search tab is fully usable for a guest with no login prompt at any point during browsing/filtering — only tapping a price placeholder or a restricted action inside a result should trigger the sign-in flow.

**Database changes**: None.

**APIs affected**: `GET /api/search` (+ optionally the province/offer/top-rated/popular variants if scoped in).

**Dependencies**: Milestone 3 (makes `/api/search` public — Search no longer depends on auth at all for its core function, only for the price-masking/restricted-action behavior it inherits from that milestone).

**Estimated complexity**: Medium-High.

**Testing checklist**:
- [ ] A guest can search, filter, and sort with no login prompt.
- [ ] Keyword search returns relevant places.
- [ ] Type/province/rating/price filters narrow results correctly.
- [ ] Sorting changes result order as expected.
- [ ] Search results correctly mask price for guests and show it for authenticated users.
- [ ] Empty results state is handled (not a blank/broken screen).
- [ ] Pagination (if results exceed one page) works.

**Expected result**: Users — logged in or not — can find places by criteria other than browsing province-by-province.

---

## Milestone 7 — Place & Province Detail Screens, Map Integration

**Goal**: Give users a real way to drill into a place or province, and make the Map tab actually useful — all fully browsable by guests.

**Description**: Currently there's no place-detail or province-detail screen at all — offers link nowhere deeper. The Map tab is a static, non-interactive view centered on a hardcoded coordinate. This milestone requires a database change (place coordinates) that should be scoped and approved before backend work starts.

**Backend tasks**:
- Migration: add nullable `latitude`/`longitude` decimal columns to `places`.
- Add `latitude`/`longitude` to `Place`'s fillable + API resource output (these are not price fields — no guest masking applies to them; location is browsable per Guest Mode rules).
- Update Admin place create/edit forms to capture coordinates.

**Flutter tasks**:
- Build a Place Detail screen (photos, description, hours, price range, rating, offers tied to it, favorite/rate actions) and a Province Detail screen (description, places list, province-wide offers) — reuse the `Province`/`Place` API responses already returned by `GET /api/provinces/{id}` and `GET /api/places/{id}`. Every field except price must render for guests with no gating; price uses the Milestone 3 placeholder; favorite/rate actions use the Milestone 2/3 resume helper.
- Update `MapPage` to plot real place markers (using the new coordinates) instead of a static camera position; tapping a marker navigates to that place's detail screen. Map browsing requires no login for any user.
- Wire navigation from offers cards / search results / province lists into these detail screens (currently nothing is tappable-through).

**Database changes**: Yes — new nullable `latitude`/`longitude` columns on `places` (additive migration, non-breaking).

**APIs affected**: `GET /api/places`, `GET /api/places/{id}` (response payload gains two new fields; already public as of Milestone 3), `POST/PUT /api/places` (accept the new fields).

**Dependencies**: Milestone 3 (place detail must already be public and price-masked before building a screen around it); Milestone 2 (auth, for favorite/rate actions on the detail screen). Can start in parallel with Milestones 4–6 since it's mostly additive.

**Estimated complexity**: High.

**Testing checklist**:
- [ ] Migration applies cleanly; existing places default to `null` coordinates without error.
- [ ] Admin can set/edit coordinates for a place.
- [ ] A guest can open place/province detail and see everything except price with no login prompt.
- [ ] Place detail screen renders all fields correctly, including when some are missing (e.g. no coordinates yet).
- [ ] Map shows correct markers for places that have coordinates; places without coordinates are excluded or clearly indicated, not crashing the map. Map is usable by guests.
- [ ] Tapping an offer/search result/province place-list entry navigates to the correct detail screen.

**Expected result**: Users — guest or logged in — can go from any list of places to a real detail view, and the Map becomes a genuine discovery surface instead of a decorative screen.

---

## Milestone 8 — Profile Management (Flutter)

**Goal**: Make the Profile tab's menu items actually do something instead of printing debug output.

**Description**: Backend already supports `GET/PUT /api/auth/profile` and `POST /api/auth/change-password`. Both Edit Profile and Change Password are explicitly login-required actions per the Guest Mode rule; "Change Language" depends on Milestone 10 (localization); "About" is static content.

**Backend tasks**: None (endpoints exist) — confirm validation rules (e.g. email uniqueness on update) match what the UI needs to surface.

**Flutter tasks**:
- Build an Edit Profile screen (name/email fields, pre-filled, calls `PUT /api/auth/profile`).
- Build a Change Password screen (current password, new password, confirmation, calls `POST /api/auth/change-password`).
- Replace the `print()` stubs on the Profile menu with real navigation to these screens (and to a static About screen).
- Show real user data (name, avatar) on the Profile tab instead of the current "Your name here" placeholder — use the authenticated `/auth/profile` response.
- A guest tapping Edit Profile or Change Password gets the Milestone 2/3 sign-in-then-resume flow rather than a dead stub.

**Database changes**: None.

**APIs affected**: `GET/PUT /api/auth/profile`, `POST /api/auth/change-password`.

**Dependencies**: Milestone 2 (auth) and Milestone 3 (guest-gate pattern).

**Estimated complexity**: Low-Medium.

**Testing checklist**:
- [ ] Profile tab shows the real logged-in user's name/avatar.
- [ ] Editing profile persists and reflects immediately in the UI.
- [ ] Changing password with wrong current password shows a clear error.
- [ ] Changing password with correct current password succeeds and (decide) either keeps the session or forces re-login — document the choice.
- [ ] A guest tapping Edit Profile/Change Password gets sign-in-then-resume, landing back on Profile afterward.

**Expected result**: Profile tab is a functional account management surface, not a set of dead buttons.

---

## Milestone 9 — Backend API Consistency Cleanup

**Goal**: Remove the accumulated inconsistencies flagged in [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md) so the API is predictable for ongoing client work.

**Description**: Duplicate route declarations, an unused parallel validation system (`Http/Requests`), and inconsistent response envelopes make the API harder to build against reliably. This is infrastructure work, best done once enough client milestones above have surfaced real usage patterns — but before the API gets much bigger. Should also fold in a review that the Milestone 3 optional-auth/price-masking pattern is applied consistently everywhere as part of this cleanup pass.

**Backend tasks**:
- Deduplicate the repeated `GET /api/provinces`, `/api/provinces/{id}`, `/api/places` route declarations in `routes/api.php`.
- Decide: adopt the existing `Http/Requests` Form Request classes everywhere (recommended) or delete them — do not leave them as dead code either way.
- Standardize `FavoriteController@index` and `SearchController@index` on the `ApiResponse` trait envelope (coordinate with whichever Flutter milestones already consumed the old shape — this is a breaking change for those screens, so sequence carefully and update both sides together).
- Add pagination to `ProvinceController@index`.
- Add a DB-level safeguard (or at least a model-level `boot()` validation) for the offers province/place exclusivity rule, so it can't be violated outside the validated HTTP path.
- Audit every place/offer response path once more to confirm the Milestone 3 price-masking rule has no gaps introduced by later milestones (e.g. a newly added endpoint that forgot to mask).

**Flutter tasks**: Update any screen consuming `FavoriteController@index`/`SearchController@index` responses to match the new standardized envelope; update province list pagination handling if the client wasn't expecting pagination there yet.

**Database changes**: None required (exclusivity safeguard can be model-level; a DB CHECK constraint is optional/MySQL-version-dependent).

**APIs affected**: `/api/provinces` (pagination added — breaking for any client assuming a flat array), `/api/favorites`, `/api/search` (envelope shape changes — breaking).

**Dependencies**: Milestones 4 and 6 (Favorites and Search clients) should exist first so this cleanup can be coordinated as one synchronized change rather than breaking shipped screens silently.

**Estimated complexity**: Medium.

**Testing checklist**:
- [ ] `routes/api.php` has exactly one declaration per route.
- [ ] All API responses (spot-check each controller) follow the standard envelope.
- [ ] Province list is paginated; Flutter province screen (wherever built) handles pages correctly.
- [ ] Attempting to create/update an offer with both or neither of province_id/place_id is rejected consistently at every entry point (API and Admin).
- [ ] Price masking (Milestone 3) still holds across every endpoint after this cleanup.

**Expected result**: One consistent, predictable API surface with no dead validation code or duplicate routes.

---

## Milestone 10 — Localization

**Goal**: Support Arabic and English properly instead of hardcoded, inconsistently-mixed strings — including the new "Sign In to View Price" and login-prompt copy introduced by Milestone 3.

**Description**: Flagged in analysis as a retrofit rather than incremental patch. Best scheduled after the core feature screens (Milestones 3–8) exist, so there's a stable set of strings to extract rather than extracting twice.

**Backend tasks**: None directly, unless error messages should also be localized per `Accept-Language` — decide scope with product before starting.

**Flutter tasks**:
- Introduce `flutter_localizations` + ARB files (or an equivalent chosen approach — confirm choice before implementation, don't assume).
- Extract all hardcoded UI strings (English and the existing Arabic fallback strings, plus the Guest Mode sign-in prompt copy from Milestone 3) into the localization system.
- Add the "Change Language" action on the Profile screen (currently a stub) to actually switch locale.
- Verify RTL layout correctness for Arabic (text alignment, icon mirroring where appropriate).

**Database changes**: None.

**APIs affected**: None, unless backend error messages are localized too (out of scope unless explicitly requested).

**Dependencies**: Milestones 3–8 ideally complete first (more stable string surface); not a hard blocker.

**Estimated complexity**: Medium-High (mostly breadth, not depth).

**Testing checklist**:
- [ ] Switching language updates all screens without requiring app restart (or documents why restart is required).
- [ ] Arabic layout renders correctly RTL, including the sign-in prompt and price placeholder.
- [ ] No leftover hardcoded strings in the screens covered by this milestone's scope.

**Expected result**: The app is usable end-to-end in both English and Arabic.

---

## Milestone 11 — Account Recovery: Password Reset & Email Verification

**Goal**: Implement the two auth-adjacent flows the schema already supports but that have no endpoints.

**Description**: `password_reset_tokens` table and `email_verified_at` column exist unused. This is a self-contained addition that doesn't block other feature work, hence lower priority despite being a common "expected" feature.

**Backend tasks**:
- Implement `POST /api/auth/forgot-password` (issues a reset token, sends email) and `POST /api/auth/reset-password` (consumes token, sets new password).
- Implement email verification send/confirm endpoints, and decide whether login should require a verified email (product decision — do not assume).
- Configure a real mail driver for the target environment (currently whatever `.env.example` defaults to — confirm before relying on it).

**Flutter tasks**:
- Add "Forgot password?" flow from the login screen (request reset, enter code/link, set new password).
- If email verification is required to log in, surface that state clearly (not a generic login error).

**Database changes**: None (tables already exist).

**APIs affected**: New endpoints under `/api/auth/*`.

**Dependencies**: Milestone 2 (auth foundation).

**Estimated complexity**: Medium.

**Testing checklist**:
- [ ] Requesting a reset for a valid email sends a token/link (verify via test mail catcher, not production email).
- [ ] Reset token is single-use and expires appropriately.
- [ ] Resetting password allows login with the new password and invalidates the old one.
- [ ] Email verification link/code correctly marks `email_verified_at`.

**Expected result**: Users can recover a lost password and (if scoped in) verify their email, without developer/DB intervention.

---

## Milestone 12 — Performance & Caching Pass

**Goal**: Address the performance gaps identified in analysis once real usage patterns from the above milestones are known.

**Description**: Deliberately last — premature caching before the API shape stabilizes (Milestone 9) risks caching the wrong thing or invalidating incorrectly. Caching of place/offer data must also respect the Milestone 3 guest/authenticated distinction (never serve a cached authenticated response with real prices to a guest, or vice versa).

**Backend tasks**:
- Add response caching for read-heavy, low-churn public endpoints (provinces list, top-rated places, popular provinces) with sensible TTL and explicit invalidation on admin writes. Cache keys for place/offer data must vary by auth state (or cache only the guest-masked variant and compute the authenticated variant fresh) to avoid leaking prices across the guest/auth boundary.
- Review/batch `Place::updateRating()` if rating volume in practice makes per-event recalculation a measured bottleneck (don't optimize speculatively — confirm with real data first).
- Confirm foreign-key indexes are actually present in the running database (not just assumed from migration FK declarations) via `SHOW INDEXES`.

**Flutter tasks**:
- Add basic client-side caching/avoid redundant refetches for static-ish data (provinces list, place images already cached by Flutter's image cache).
- Add retry/backoff or at least a manual "retry" affordance on error states across all blocs (currently only a static error message).

**Database changes**: Possibly missing indexes added if the audit above finds gaps.

**APIs affected**: No shape changes — response headers (caching) and latency only.

**Dependencies**: Milestone 9 (stable API surface) and Milestone 3 (guest/auth response distinction) should land first.

**Estimated complexity**: Medium.

**Testing checklist**:
- [ ] Cached endpoints return updated data promptly after an admin change (no stale-cache regressions).
- [ ] A cached response never leaks a real price to a guest, or a masked/null price to an authenticated user.
- [ ] Measured latency improvement on the targeted endpoints (before/after comparison).
- [ ] Retry affordance works after a simulated network failure.

**Expected result**: Noticeably snappier public browsing, without sacrificing data freshness after admin edits or violating the guest price-masking rule.

---

## Milestone 13 — Test Coverage Buildout

**Goal**: Bring automated test coverage from "essentially none" to a baseline that protects the business rules most prone to silent regression — including the new Guest Mode rule.

**Description**: Ongoing/parallel-track work rather than a single blocking milestone — but called out explicitly so it doesn't get perpetually deferred. Should track each feature milestone above (a milestone isn't "done" without its own tests per its checklist), plus this dedicated pass for cross-cutting logic.

**Backend tasks**:
- Feature tests for: rating aggregation correctness (`Place::updateRating()`), favorite uniqueness constraint, offer province/place exclusivity, auth token issuance/revocation, admin-role gating on `/admin/*`.
- Feature tests specifically for Guest Mode: unauthenticated requests to places/search/provinces/offers succeed with price fields masked; authenticated requests to the same endpoints return real prices; restricted-action endpoints (favorites, ratings, profile) still correctly reject unauthenticated requests.
- Unit tests for model helper methods (`hasRatedPlace`, `hasFavoritedPlace`, `isRestaurant`, `isProvinceOffer`, etc.).

**Flutter tasks**:
- Widget/bloc tests for each Bloc introduced in Milestones 2–8 (state transitions, at minimum happy-path + one error-path per bloc).
- Specific tests for the login-and-resume helper (Milestone 2/3): guest triggers a restricted action → prompted → logs in → lands back on the original screen with the action completed.

**Database changes**: None (test database/factories only).

**APIs affected**: None (test-only).

**Dependencies**: Runs alongside every other milestone; this entry represents the catch-up pass for what's already shipped without tests (i.e., current Offers flow) plus enforcement going forward.

**Estimated complexity**: Medium (spread over time).

**Testing checklist**:
- [ ] CI (or at minimum a documented local command) runs the full backend PHPUnit suite.
- [ ] CI/local command runs Flutter widget/bloc tests.
- [ ] Core business rules (rating aggregation, favorite/offer uniqueness/exclusivity, Guest Mode price masking) have explicit regression tests.

**Expected result**: Future changes to auth, ratings, favorites, offers, and guest access are protected by tests that fail loudly instead of shipping silent regressions.

---

*Update this plan as milestones complete or priorities shift — do not silently reorder without noting why. Reflect completion status in [CURRENT_STATUS.md](CURRENT_STATUS.md), not by deleting rows here.*
