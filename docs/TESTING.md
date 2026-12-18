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

## Live end-to-end checks (hosted Supabase, 17/12/2026)

Database applied via the Supabase MCP: the three migrations, both demo accounts (supplier role granted with
`admin_grant_supplier`) and the seed (11 categories, 70 listings: 67 published, 3 drafts). Production web build served
locally (`scripts/serve_web.cjs`) against `ntfahosojgyyhkikjoow.supabase.co`, narrow (~400 px) browser viewport.
Stock figures were cross-checked in the database after each step.

| # | Actor | Check | Result |
|---|---|---|---|
| 1 | Visitor | Home page shows live counts (67 published listings, 4 pickup locations) | Passed |
| 2 | Buyer | Sign in as `jordi.ferrer@demo-irx.test`; header shows "Jordi" | Passed |
| 3 | Buyer | Search `6205 2rs` returns exactly `6205-2RS` (1 result); `6205-2Z` is **not** offered | Passed |
| 4 | Buyer | Listing detail shows price, 8 available, pickup, supplier card, "no substitutes" note | Passed |
| 5 | Buyer | Reference confirmation `6205-2Z` is rejected ("Does not match 6205-2RS…") | Passed |
| 6 | Buyer | Reference `6205 2rs`, qty 2, pickup Sat 19 Dec → IRX-00001 created, "Pending supplier", €25.00 | Passed |
| 7 | DB | Pending request reserves nothing (reserved 0, available 8) | Passed |
| 8 | Supplier | Sign in as `marta.puig@demo-irx.test`; header shows SUPPLIER badge | Passed |
| 9 | Supplier | IRX-00001 appears in Incoming requests with buyer contact details | Passed |
| 10 | Supplier | Accept & reserve → "2 units reserved"; DB total 8, reserved 2, available 6 | Passed |
| 11 | Supplier | Confirm handover → recorded; status stays *accepted* (not yet an exchange) | Passed |
| 12 | Supplier | Dashboard: 70 total, 67 published, 3 drafts, 1 out of stock, 1 accepted, 0 confirmed exchanges | Passed |
| 13 | Buyer | Confirm handover → request moves to Closed; DB status *completed* | Passed |
| 14 | DB | Stock deducted on completion: total 6, reserved 0, available 6 | Passed |
| 15 | DB | Audit trail: created › accepted › supplier_confirmed › buyer_confirmed › completed | Passed |

Demo passwords were set and typed by the project owner, never by the agent.

The completed test exchanges were kept in the live data on purpose (see the recorded re-run below for the
current stock figures).

### Recorded re-run (IRX-00002)

A second full run was recorded as a 21-step captioned video (one screenshot per step; the owner's Mac lacked
screen-recording permission for a continuous capture). Saved outside the repo at
`~/Desktop/IRX_live_test_recording/` (MP4 with subtitle track, `.srt`, `captions.txt`, `frames/`).
It repeats checks 1–15 with 3 units and additionally covers, all passed:

* Route protection: signed-out visit to `/account/requests` redirects to Sign in and returns afterwards.
* Over-quantity: 10 units against 6 available → "Only 6 units are available."
* Duplicate open request for the same listing → "You already have an open request for this listing" (no row created).
* Buyer and supplier notes shown to both parties; accepted stock disappears from the public catalogue (6 → 3 available).
* Completion deducts stock (6 → 3); listing `6205-2RS` now has 3 units after both kept exchanges.

**Findings from the re-run**

1. The duplicate-request error banner rendered at the top of the form, off-screen from the submit button on narrow
   viewports, so the click appeared to do nothing. **Fixed:** server errors now render directly above the
   "Send availability request" button (`request_form_page.dart`). Re-verified live: a second LC1D18BD request shows
   the error next to the button.
2. The home-page suggestion chip "contactor 24 V" returned no listings ("24 V" exists only in `specs`, which search
   does not index). **Fixed:** chip replaced by the exact reference `LC1D18BD` (`home_page.dart`). Re-verified live:
   the chip opens 1 listing; all five chips return at least one published listing.

The fix verification also exercised the **withdraw** path live: the test request (IRX-00006, request numbers 3–5 were
consumed by rejected duplicate inserts) was withdrawn by the buyer and moved to Closed.

### Not yet covered live

Registration of a new account, session persistence across reloads, the decline path, catalogue pagination and filters, image upload, profile editing,
and desktop-width layouts with data. These are covered by `tests/lifecycle_test.sql`
(database logic) and widget tests where applicable.

## Known limitations

* No public deployment yet (no Vercel/GitHub access in the session).
* Distances are stored estimates from Barcelona centre, not geocoded from the buyer's location.
* No e-mail notifications to suppliers/buyers; parties must open the app to see status changes.
* No realtime updates; pages refresh on actions or via Refresh buttons.
* E-mail address changes are not offered in the UI (Auth-managed).
* Safari/Firefox, screen readers and physical mobile devices were not tested.

## 2026-12-18 — Optional reference re-check
Migration `20261218000100_optional_reference_check.sql` applied to the hosted project via Supabase MCP. Tested against the live database as the demo buyer inside a rolled-back transaction:
| Case | Result |
|---|---|
| No reference typed | Request created, `reference_confirmed_at` NULL |
| Matching reference typed (different case/separators) | Request created, `reference_confirmed_at` set |
| Wrong reference typed | Blocked with `IRX_REFERENCE_MISMATCH` |
Also passed on the local scratch database. `flutter analyze`, 19 tests and the release build pass. Not yet clicked through in the browser: the buyer password in `DEMO_CREDENTIALS.local.md` was rejected by the hosted project.

## 2026-12-18 — Demo payment step and supplier-only handover
Migration `20261218000200_demo_payment_step.sql` applied to the hosted project via Supabase MCP.
Live run on request IRX-00008 inside a rolled-back transaction (no data changed):
| Step | Result |
|---|---|
| Jordi pays (demo) | status `confirmed`, reference `DEMO-00008-…` |
| Jordi tries to withdraw after paying | Blocked: `IRX_INVALID_TRANSITION` |
| Jordi tries to confirm the handover | Blocked: `IRX_FORBIDDEN: Only the supplier confirms the handover.` |
| Marta confirms the handover | status `completed`, stock 2 → 1 |
Local scratch database: full `lifecycle_test.sql` passes (handover blocked before payment; events `created, accepted, paid, supplier_confirmed, completed`). `flutter analyze` clean, 19 tests pass, release build OK. The new buttons were not clicked in the browser (demo passwords in the local credentials file are rejected by the hosted project).
