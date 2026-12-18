# Database, authorization and business logic

All objects live in schema `public` of the Supabase project. Migrations are plain SQL in `supabase/migrations/` and can
be reviewed, re-run on a fresh project, or applied with the Supabase CLI (`supabase db push`) once the project is linked.

## Entity relationships

```
auth.users 1─1 users 1─0..1 suppliers 1─* parts *─1 categories
                 │                         │ 1─* part_images (Storage: part-images/<supplier>/<part>/<file>)
                 │ buyer                    │
                 └──────* availability_requests *──┘ (part_id, supplier_id)
                               1─* request_events (append-only history)
```

| Table | Purpose | Key constraints |
|---|---|---|
| `users` | Application profile for every Auth identity | PK = FK `auth.users.id` (cascade); unique lower(email); length checks |
| `suppliers` | Optional supplier capability of a user | `user_id` UNIQUE FK → users (one supplier per user); no insert/delete for clients |
| `categories` | 11 part categories | unique slug |
| `parts` | Listings | `numeric(12,2)` price ≥ 0; `quantity_total ≥ quantity_reserved ≥ 0`; generated `quantity_available`, `reference_norm`; status ∈ draft/published/archived; condition ∈ new/unused_surplus/used/refurbished |
| `part_images` | Uploaded photos | unique storage path; cascade with part |
| `availability_requests` | Buyer requests and exchanges | quantity > 0; status check; snapshots of name, reference, brand, condition, unit price, pickup city; generated subtotal; partial UNIQUE (buyer, part) while pending/accepted/confirmed; `paid_at` + `payment_reference` (demo payment); completed ⇒ supplier handover confirmation and payment (or legacy buyer confirmation) |
| `request_events` | Status history / audit | event & role checks |

Indexes cover supplier, category, status+recency, price, distance, availability, normalised reference, and request lookups by buyer, supplier and part.
Timestamps are `timestamptz` (UTC); pickup dates are `date` and "today" is evaluated in `Europe/Madrid`.

### Supplier privileges

A user *is* a supplier when a `suppliers` row references them — no boolean flag. Clients have no INSERT privilege or
policy on `suppliers`; supplier status is granted only through `public.admin_grant_supplier(email, …)`, which is revoked
from `anon` and `authenticated` and can only be run from the SQL editor / service role.

### Profile provisioning

`on_auth_user_created` (trigger on `auth.users`, SECURITY DEFINER) creates the `users` row from sign-up metadata
(`first_name`, `last_name`, `company_name`, …). New users are ordinary users. Existing identities are backfilled by the migration.

## Row-Level Security

RLS is enabled on every table; table privileges are revoked and re-granted per column (least privilege).

| Table | anon | authenticated |
|---|---|---|
| users | — | SELECT own row; SELECT buyers who sent requests to *my* supplier; UPDATE own row, only name/phone/job/company columns |
| suppliers | SELECT (public business card only) | SELECT; UPDATE own (public columns) — no INSERT/DELETE |
| categories | SELECT | SELECT |
| parts | SELECT published | SELECT published, own (any status), and parts I have requested; INSERT/UPDATE own only; `quantity_reserved` and `supplier_id` not updatable; no DELETE (archive instead) |
| part_images | SELECT for visible parts | write only for own parts |
| availability_requests | — | SELECT as buyer or as supplier of the listing; **no direct INSERT/UPDATE/DELETE** |
| request_events | — | SELECT for either party |
| storage.objects (`part-images`) | read | INSERT only under `<my supplier id>/<my part id>/`; UPDATE/DELETE only under my supplier folder |

## Request lifecycle (server-side functions)

```
            create (buyer)            accept (supplier, reserves stock)
   ─────────▶ pending ─────────────────────▶ accepted ──(buyer ✓ + supplier ✓)──▶ completed
                │  ╲ decline (supplier)        │   ╲ decline / cancel reservation (supplier, releases)
                │   ╲──────▶ declined ◀────────┘
                └─ withdraw (buyer) ─▶ withdrawn ◀─ withdraw (buyer, releases) ─┘
```

| Function | Who | Validation |
|---|---|---|
| `create_availability_request(part, qty, pickup_date, reference_confirmation, note)` | signed-in user | listing published; not own listing; 1 ≤ qty ≤ available; pickup tomorrow…+30 days (Madrid); optional reference re-check: if the buyer typed a reference, its normalised form must equal the listing's (`reference_confirmed_at` set), otherwise it is skipped (null); one open request per buyer+listing; snapshots stored |
| `withdraw_availability_request(id)` | buyer | pending/accepted, no handover confirmation yet; releases reservation if accepted |
| `respond_to_availability_request(id, accept, note)` | owning supplier | accept only from pending, locks the part row `FOR UPDATE`, rejects if unreserved stock < qty, then reserves; decline from pending/accepted (releases) |
| `pay_for_request(id)` | buyer of the request | accepted only; **simulated payment** (no provider, nothing charged); sets `paid_at`, a `DEMO-…` reference and status `confirmed` |
| `confirm_exchange(id)` | owning supplier only | confirmed (paid) only; completes atomically and deducts qty from `quantity_total` and `quantity_reserved`; buyers get `IRX_FORBIDDEN` |
| `supplier_dashboard_stats()` | supplier | metrics from live rows |

Errors are raised as `IRX_<CODE>: message`; the app maps them to readable text. All functions use `SECURITY DEFINER`
with `search_path = ''` and are executable only by `authenticated`.

**Stock semantics.** A pending request never reserves stock. Acceptance reserves; withdrawal/decline releases; completion
removes units physically. `quantity_total ≥ quantity_reserved` is a CHECK constraint, so concurrent or conflicting
operations can never make stock negative, and a supplier cannot reduce stock below what is promised.

**North Star.** Monthly completed exchanges = requests with `status = 'completed'` grouped by `completed_at` month
(the second confirmation), shown on the supplier dashboard.

## Applying the migrations

No Supabase management token, database password or CLI link was available to the implementer, so the SQL was **not**
applied automatically. Apply it from the Supabase dashboard → SQL editor:

1. Run the three migration files in order.
2. Run `supabase/private/demo_accounts.local.sql` (git-ignored; contains demo passwords hashed with bcrypt on insert).
3. Run `supabase/seed/seed_inventory.sql`.

Or paste `supabase/private/setup_everything.local.sql` (all of the above) once. The seed is idempotent (re-running does
not duplicate listings); the migrations are meant to run once on a project without IRX tables.

With the CLI instead: `supabase link --project-ref ntfahosojgyyhkikjoow && supabase db push`, then run steps 2–3.

Regenerate the inventory seed with `python3 supabase/seed/generate_inventory.py > supabase/seed/seed_inventory.sql`.

## Demo accounts

| Account | Profile | Capabilities |
|---|---|---|
| Supplier | Marta Puig Soler, commercial & stock manager, *Recanvis Industrials Vallès, S.L.* (Sabadell) — fictional | Marketplace, account, supplier dashboard; owns all 70 listings across 4 pickup sites |
| Normal user | Jordi Ferrer Vidal, maintenance manager, *Envasos del Garraf, S.L.* (Vilanova i la Geltrú) — fictional | Marketplace, account, requests; no supplier record |

Credentials are only in `DEMO_CREDENTIALS.local.md` (git-ignored). Both use the non-routable `demo-irx.test` domain, so
no e-mail is ever delivered to a real person. They are created confirmed, so e-mail confirmation can stay enabled for
real sign-ups.

## Local verification

`supabase/tests/local_stub.sql` provides minimal stand-ins for Supabase's `auth`/`storage` schemas and roles so the
migrations, seeds and `supabase/tests/lifecycle_test.sql` can run on plain PostgreSQL. See TESTING.md.

## Request lifecycle (since 2026-12-18, migration `20261218000200_demo_payment_step.sql`)
```
pending ──supplier approves (reserves units)──▶ accepted   "Approved · awaiting payment"
accepted ──buyer pays (DEMO, simulated)───────▶ confirmed  "Confirmed · paid"
confirmed ──supplier confirms handover────────▶ completed  stock deducted
pending/accepted ──buyer withdraws──▶ withdrawn   (reservation released)
pending/accepted ──supplier declines──▶ declined  (reservation released)
```
Approval (supplier) and confirmation (buyer payment) are separate steps. After payment the request can no longer be withdrawn or declined. Only the supplier confirms the handover. Rows completed under the earlier two-confirmation flow remain valid.
