# Massar — Project Overview (Business Perspective)

> Written so a new developer, designer, or product person can understand what Massar does and how users move through it — without reading any code. For technical details (schema, endpoints, architecture) see [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md). For what's built vs. not, see [CURRENT_STATUS.md](CURRENT_STATUS.md).

---

## 1. What the Application Does

Massar is a mobile app for discovering tourist destinations in Syria. It's organized around a simple hierarchy:

```
Province (e.g. "Latakia")
  └── Places within it: Restaurants and Hotels
        └── Ratings and Favorites on each place
  └── Offers: discounted deals tied to the whole province or to one specific place
```

A user opens the app, browses provinces or jumps straight to a feed of current offers, drills into a place to see its details, photos, and rating, and can favorite it or leave their own rating. A separate, web-based **admin dashboard** lets the Massar content team manage all of this data (add provinces, upload place photos, publish offers) without touching code.

## 2. User Journey (High Level)

```
Splash screen (branding, 2s)
   ↓
Home tab bar: [Profile] [Favorites] [Home/Offers] [Search] [Map]
   ↓
Browse offers / provinces / places  →  View place detail  →  Rate / Favorite
   ↓
(If not logged in) → Login prompt appears wherever personalization or pricing is needed
```

The app is designed to let a user **browse without an account** — offers, provinces, places, images, hours, ratings, map, and search are all fully viewable by a guest — and only require login when the user wants to see actual prices or do something personal: save a favorite, leave a rating, or view/edit their profile. See §3 Guest Mode below for the precise rules and the exact login-prompt-and-resume behavior.

## 3. Guest Mode

> **This is a confirmed business rule, not an implementation detail — do not change this logic without explicit approval.**

Massar fully supports **Guest Mode**: a user can use almost the entire application without ever creating an account. Browsing is the default, frictionless experience; an account is only required for a small set of personal or premium interactions.

### What Guests Can Do (No Login Required)

A guest — someone who has opened the app and not signed in — can freely:
- Browse all Syrian provinces.
- Browse restaurants.
- Browse hotels.
- Browse offers.
- Browse place details (description, hours, etc.).
- Browse images.
- Browse opening hours.
- Browse ratings (the aggregate score and existing reviews).
- Browse a place's location on the map.
- Use **Smart Search** (keyword/type/province/rating/price filtering and sorting) to find places.

Guests should have a genuinely great browsing experience — nothing in the list above should ever trigger a login prompt.

### What Guests Cannot See: Prices

The one piece of information hidden from guests is **actual prices**. Wherever the app would normally show a concrete price — a place's price range, an offer's price — a guest instead sees a **"Sign In to View Price"** placeholder (or simply "Sign In") in place of the number. There is no partial reveal (no blurring, no rounding) — the real value simply isn't shown until the user is authenticated. Once the user signs in, real prices appear everywhere they're relevant.

### What Requires Authentication

Beyond viewing prices, a guest cannot:
- Add a place to Favorites.
- Remove a Favorite.
- Submit a Rating.
- Edit Profile.
- Change Password.

Every other part of the browsing experience — provinces, places, hotels, restaurants, offers, images, hours, ratings display, map, search — stays open to guests.

### The Sign-In Prompt Pattern

Whenever a guest attempts a restricted action (tapping Favorite, trying to rate, opening Edit Profile or Change Password, or tapping a "Sign In to View Price" placeholder), the app follows one consistent pattern:

1. Show a login prompt.
2. Redirect to the Login screen.
3. After a successful login, automatically return to the exact screen the guest was on.
4. Continue — automatically complete — the action the guest originally attempted (e.g. the favorite they tried to add is added immediately after login, without them having to tap it again).

This "interrupt → authenticate → resume" pattern is what makes the auth boundary feel like a light touch rather than a wall: the guest never loses their place in the app and never has to repeat an action they already expressed intent to do.

### Why This Matters

Authentication in Massar exists **only** to gate premium/personal interactions and hidden pricing information — never to gate content discovery. If a change would require login just to *view* something (a place, a province, an offer, search results, images, hours, ratings, or the map), that change is against the business rule and must not ship without explicit approval.

## 4. Login Flow

**Intended experience**: from the home screen, a "Login" affordance is always visible when the user isn't authenticated. Tapping it opens a login screen where the user can:
- Enter email + password (registered account), or
- Sign in with Google, or
- Sign in with Facebook.

On success, the user is taken back to where they were, now recognized as logged in — their avatar/profile becomes accessible, and favorite/rate actions become available instead of prompting for login.

**Logout** happens from the Profile tab and should return the user to the anonymous browsing state (favorites/ratings actions again prompt for login).

## 5. Province Flow

A province represents a region of Syria (e.g. a city or governorate) with a name, a description, and a cover image. Opening a province shows:
- Its **places** (restaurants and hotels within it), typically ordered by rating so the best-reviewed spots surface first.
- Any **offers** scoped to that whole province (as opposed to one specific place).

Provinces are the primary way users browse geographically — "what's good in this region" — as opposed to Search, which lets them cut across regions by keyword or filter.

## 6. Restaurant Flow

Restaurants are one of the two "place" types. Each restaurant has a name, description, one or more photos, a price range (min–max), opening/closing hours, and an aggregate rating built from user reviews. A user browsing a province (or filtering Search/Places by type = restaurant) can open a restaurant's detail page to see all of this — a guest sees everything except the price range, which is replaced with a "Sign In to View Price" prompt (see §3 Guest Mode) — plus any offer currently tied to that specific restaurant. Favoriting or rating it is available to any user, but a guest attempting either is first routed through the sign-in prompt and returned to this exact screen afterward to complete the action.

## 7. Hotel Flow

Hotels work identically to restaurants at the data level — same fields (photos, price range, hours, rating) — just filtered by type = hotel. The distinction exists so users (and the Search/filter UI) can narrow down "where to eat" vs. "where to stay" within a province. The same guest-mode rules apply: price range is hidden behind a sign-in prompt for guests, while photos, hours, rating, and location remain fully visible without an account.

## 8. Offers Flow

Offers are time-limited (conceptually — see Known Gaps in [CURRENT_STATUS.md](CURRENT_STATUS.md), start/end dates aren't modeled yet) promotional deals with a title, description, image, a discount percentage, and a price. Each offer belongs to **either** an entire province **or** one specific place — never both, never neither. This lets the platform advertise both broad regional promotions ("20% off dining in Latakia this month") and specific ones ("Buy one get one free at [Restaurant Name]"). The home feed's primary content today is this offers list.

A guest sees an offer's title, description, image, and discount percentage — the "teaser" that makes the deal compelling — but the concrete price is hidden behind the same "Sign In to View Price" prompt used elsewhere. *(Open question, not yet confirmed: whether the discount percentage itself should also be hidden from guests — see the note in [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) §10 Guest Mode & Price Visibility Rules.)*

## 9. Favorites Flow

A logged-in user can favorite any place (restaurant or hotel) to build a personal shortlist, and unfavorite it later. A place can only be favorited once per user (duplicate favorites are rejected). The Favorites tab is meant to show this personal list, letting the user quickly return to places they've bookmarked, without having to re-search or re-browse by province.

Favoriting is a login-required action per §3 Guest Mode: a guest tapping the favorite icon anywhere in the app is shown the sign-in prompt, taken to Login, and returned to the exact place they were viewing with the favorite applied automatically once they've signed in — they never need to tap it a second time.

## 10. Ratings Flow

A logged-in user can rate any place on a 1–5 scale. A user can only have one rating per place — rating again updates their existing score rather than adding a second one. Every time a rating is added, changed, or removed, the place's overall aggregate rating (shown to all users) is automatically recalculated, so the displayed rating always reflects the current average of all submitted ratings.

Guests can freely **view** ratings (the aggregate score and any reviews) — that's pure browsing. **Submitting** a rating is login-required, following the same sign-in-then-resume pattern as Favorites (§3, §9).

## 11. Search Flow

Search lets a user cut across provinces to find places directly — by keyword, place type (restaurant/hotel), province, minimum rating, and price range, with sortable results (by rating, price, name, or recency). There are also dedicated "discovery" views intended for the home experience: top-rated places overall, and the most popular provinces (by number of places). Offers and provinces can also be searched by keyword. This is the flow a user reaches for when they know roughly what they want ("cheap hotel in Aleppo, 4+ stars") rather than browsing province-by-province.

**Smart Search is fully available to guests** — it is a browsing tool, not a personal feature, and must never require login (§3 Guest Mode). Price-range filtering itself works normally for a guest (they can filter by a price bracket), but individual results still show "Sign In to View Price" instead of the actual figure, exactly as everywhere else.

## 12. Profile Flow

The Profile tab is the logged-in user's home base: their name and avatar, and access to account-level actions — editing profile details (name/email), changing password, changing app language, and an "About" section. If the user isn't logged in, this tab instead prompts them to log in — Edit Profile and Change Password are both explicitly login-required actions per §3 Guest Mode.

## 13. Admin Workflow

Separately from the mobile app, the Massar operations team uses a web-based **admin dashboard** (accessed via browser login, restricted to accounts with an "admin" role) to run the content side of the platform:

1. **Log in** with an admin account (separate from the mobile app's user accounts — a distinct role, not just any registered user).
2. **Dashboard home** shows at-a-glance stats: total users, offers, places, provinces, ratings, and favorites, plus the most recently added users and offers — a quick pulse-check on platform activity.
3. **Manage Provinces**: create/edit/delete provinces — name, description, cover image.
4. **Manage Places**: create/edit/delete restaurants and hotels — name, type, description, multiple photos, price range, hours, and which province they belong to.
5. **Manage Offers**: create/edit/delete promotional offers, choosing whether each one applies to a whole province or a single place, with an image, discount, and price.
6. **Manage Users**: view the user list and adjust a user's role (promote to admin, or correct back to regular user) — account creation itself happens through the mobile app, not the dashboard.
7. **Review Ratings**: view all submitted ratings across the platform (read-only) — useful for spotting suspicious activity or gauging sentiment, though the dashboard doesn't currently support moderating (editing/removing) individual ratings.

This workflow is how all the content a mobile user sees (provinces, places, offers) actually gets into the system — there is no self-service way for end users to add places or offers themselves.

---

*For what's actually implemented today vs. this intended design, see [CURRENT_STATUS.md](CURRENT_STATUS.md). For the plan to close the gaps, see [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md).*
