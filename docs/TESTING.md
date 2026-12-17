# Testing and quality assurance

Results below are from actual runs on 17 December 2026. Nothing is reported as passed unless it was executed.

## Automated checks

| Check | Command | Result |
|---|---|---|
| Static analysis | `flutter analyze` | **Passed** — no issues |
| Unit & widget tests (19) | `flutter test` | **Passed** — reference matching (incl. 2RS vs ZZ/2Z suffixes), quantity validation (blank, 0, negative, decimal, exponent, text, excess, zero stock), pickup window (year boundary, leap day, inclusive bounds), cent-exact subtotals (HW2 values €37.50, €88.20), catalogue query URL round-trip & pagination, model parsing, all 16 illustrations paint |
| Production build | `flutter build web --release` | **Passed** (~42 s; Wasm dry run also succeeded) |

## Database logic (PostgreSQL 18, Supabase stand-ins)

`supabase/tests/local_stub.sql` → 3 migrations → demo accounts → inventory seed → `supabase/tests/lifecycle_test.sql`.
All migrations and seeds applied without errors; **70 listings** (67 published, 3 drafts, 1 out of stock). Lifecycle test results:

| Scenario | Result |
|---|---|
| Anonymous sees only published parts (67), cannot read `users`, cannot call request functions | Passed |
| Buyer sees only own profile; cannot create a supplier record; cannot update another supplier's part (0 rows) | Passed |
| Quantity above stock → `IRX_QUANTITY_EXCEEDS_STOCK`; wrong suffix (6205-ZZ for 6205-2RS) → `IRX_REFERENCE_MISMATCH`; today as pickup → `IRX_PICKUP_DATE_INVALID` | Passed |
| Valid request "6205 2rs", 3 units → pending, subtotal €37.50 | Passed |
| Second open request on same listing → `IRX_DUPLICATE_OPEN_REQUEST`; direct INSERT on requests → permission denied | Passed |
| Second buyer cannot see first buyer's requests; non-supplier cannot accept → `IRX_FORBIDDEN` | Passed |
| Supplier sees both requests and both buyer profiles | Passed |
| Accept 3 of 8 → reserved 3; accepting other buyer's 6 → `IRX_INSUFFICIENT_STOCK` (over-allocation prevented) | Passed |
| Supplier cannot write `quantity_reserved`; cannot set total (2) below reserved (3) | Passed |
| Supplier confirms handover → still accepted; buyer confirms → completed, stock 8→5, reserved 3→0 | Passed |
| Event history: created, accepted, supplier_confirmed, buyer_confirmed, completed | Passed |
| Supplier creates draft listing; cannot delete parts | Passed |
| Buyer cannot see drafts; withdraw pending request → withdrawn | Passed |
| Dashboard stats computed from rows (70 total, 67 published, 3 unpublished, 1 out of stock …) | Passed |

## Browser checks (production build, local preview)

| Check | Result |
|---|---|
| App boots, masthead, hero, search and illustrations render at 1280 px | Passed |
| With the hosted database not yet migrated, catalogue requests return 404 and the app shows the error state with retry | Passed (expected) |

## Pending — requires the SQL to be applied to the hosted Supabase project

Live end-to-end checks against `ntfahosojgyyhkikjoow.supabase.co` (demo logins, session persistence, registration,
catalogue pagination across all listings, request submission/withdrawal, supplier accept/decline, image upload,
profile editing, route protection, responsive layouts with data) have **not** been run yet, because the database had no
IRX tables and no management access was available. See DATABASE.md → *Applying the migrations*.

## Known limitations

* No public deployment yet (no Vercel/GitHub access in the session).
* Distances are stored estimates from Barcelona centre, not geocoded from the buyer's location.
* No e-mail notifications to suppliers/buyers; parties must open the app to see status changes.
* No realtime updates; pages refresh on actions or via Refresh buttons.
* E-mail address changes are not offered in the UI (Auth-managed).
* Safari/Firefox, screen readers and physical mobile devices were not tested.
