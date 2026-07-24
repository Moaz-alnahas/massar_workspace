# Massar — AI Development Rules

> These rules apply to any AI-assisted (or human) work on this codebase. They must be followed **before every task**, not just read once. If a rule conflicts with a specific user instruction in a given session, the explicit instruction for that session wins for that task only — these rules are the default behavior, not an override of direct requests.

---

## Before Starting Any Task

1. **Always read all documentation files before changing code.**
   Read [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md), [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md), [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md), [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md), and [CURRENT_STATUS.md](CURRENT_STATUS.md) before touching any file. Stale assumptions cause duplicated work and broken contracts between Flutter and Laravel.

2. **Never modify architecture without approval.**
   Layering (core/presentation/route in Flutter; API/Admin controller split in Laravel), state management pattern (BLoC), DI approach (GetIt), and auth mechanism (Sanctum) are established. Propose changes; don't make them unilaterally.

3. **Never invent APIs.**
   Only use endpoints that exist and are actually routed in `routes/api.php`. Several controller methods exist but aren't routed (see [CURRENT_STATUS.md](CURRENT_STATUS.md)) — verify with `grep`/route inspection, not assumption, before writing client code against a path.

4. **Never duplicate APIs.**
   If a backend endpoint already does what's needed (even under a slightly different name), reuse or extend it rather than adding a near-identical new one.

5. **Never duplicate models.**
   One Eloquent model per table, one Dart model per API resource shape. If an existing model is close but not exact, extend/adjust it (with approval per rule 2 if it's a shared/foundational model) rather than creating a parallel one.

6. **Never duplicate repositories.**
   Same principle on the Flutter side — one repository/service per backend resource. Check `lib/app/` for an existing repository before adding a new one for the same data.

7. **Reuse existing code whenever possible.**
   Widgets, blocs, validation rules, response helpers (`ApiResponse` trait), and network wrappers (`DioService`) should be reused and extended, not reimplemented per feature.

## Scope Discipline

8. **Keep Flutter and Laravel synchronized.**
   A backend response-shape change and its Flutter model/parsing update ship together, not as separate untracked tasks. Never leave one side of the stack out of date with the other.

9. **Never modify unrelated files.**
   Touch only the files required for the task at hand. Don't opportunistically refactor, rename, or "clean up" adjacent code as a side effect.

10. **Never work on more than one feature at a time.**
    Complete, verify, and get approval on one milestone/feature (per [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)) before starting the next, even if the next one seems quick.

## Before Writing Code

11. **Explain the implementation plan before coding.**
    Describe the approach, the files involved, and how it fits the existing architecture — in plain terms — before making changes.

12. **List every file that will be modified.**
    Give an explicit file list (existing files to edit + any genuinely new files) as part of the plan.

13. **Wait for approval before implementation.**
    Do not start writing code until the plan and file list have been explicitly approved.

## After Implementation

14. **After implementation, review all modified files.**
    Re-read every changed file as a final pass before declaring the task done.

15. **Fix compile errors.**
16. **Fix runtime errors.**
17. **Fix imports.**
    Don't leave a task "mostly working" — a task isn't complete if the app doesn't build/run cleanly.

18. **Verify API compatibility.**
    Confirm the request/response shapes actually match between what Flutter sends/expects and what Laravel returns — don't assume based on the plan; check the real payload.

19. **Verify database compatibility.**
    Confirm any new/changed migration applies cleanly and existing data isn't broken (nullable additions, safe defaults, no destructive column changes without an explicit, approved migration plan).

20. **Verify Flutter compatibility.**
    Confirm the change works across the states the app can actually be in (logged in/out, offline, empty list, error response) — not just the happy path.

## Documentation Upkeep

21. **Update [CURRENT_STATUS.md](CURRENT_STATUS.md) after every completed task.**
    Move the relevant feature's status forward, note any new known bug, and update "Next Priority" if it changed.

22. **Update [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) if architecture changes.**
    Schema, endpoint, convention, or architecture changes must be reflected there in the same task — not deferred to "later."

## Judgment

23. **Never assume business logic.**
    Rules like "exactly one of province_id/place_id," "one rating per user per place," or what happens on logout are deliberate — don't infer or invent new business rules without confirming.

24. **Ask questions when requirements are unclear.**
    If a task description is ambiguous (e.g. "add notifications" with no scoping — see [CURRENT_STATUS.md](CURRENT_STATUS.md) Notifications section), ask rather than guessing and building the wrong thing.

---

*These rules exist to keep a two-codebase project (Flutter + Laravel) coherent as work proceeds incrementally. Follow them by default; flag explicitly if a specific task requires deviating from one.*
