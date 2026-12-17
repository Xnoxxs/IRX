# IRX · Industrial Resource Exchange — Flutter Web application

B2B marketplace for surplus industrial spare parts in Catalonia (Technical Product Management, HW3).
Flutter Web front end on Supabase (PostgreSQL, Auth, Storage, Row-Level Security). No custom backend.

| Document | Contents |
|---|---|
| [docs/PRODUCT_SCOPE.md](docs/PRODUCT_SCOPE.md) | Scope, requirements, evidence vs hypotheses, decisions, academic mapping |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Code structure, state management, routing, data access |
| [docs/DATABASE.md](docs/DATABASE.md) | Schema, relationships, RLS, request lifecycle, migrations, demo accounts |
| [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) | Vercel + GitHub deployment, environment configuration |
| [docs/TESTING.md](docs/TESTING.md) | What was tested, results, known limitations |

## Quick start

```sh
flutter pub get
flutter run -d chrome          # development
flutter analyze && flutter test
flutter build web --release    # production bundle in build/web
node scripts/serve_web.cjs     # preview build/web at http://127.0.0.1:5181 with SPA fallback
```

The Supabase URL and publishable (public) key default to the IRX project in `lib/app/config.dart` and can be overridden with
`--dart-define=SUPABASE_URL=…` / `--dart-define=SUPABASE_PUBLISHABLE_KEY=…`. Never add secret or service-role keys.

## Database setup (once)

Run in the Supabase SQL editor, in order (details in docs/DATABASE.md):

1. `supabase/migrations/20261217000100_schema.sql`
2. `supabase/migrations/20261217000200_security_and_logic.sql`
3. `supabase/migrations/20261217000300_storage.sql`
4. `supabase/private/demo_accounts.local.sql` (git-ignored; creates the two demo identities and the supplier record)
5. `supabase/seed/seed_inventory.sql` (11 categories, 70 fictional listings)

`supabase/private/setup_everything.local.sql` concatenates all five for a single paste. Demo credentials are in the
git-ignored `DEMO_CREDENTIALS.local.md`.
