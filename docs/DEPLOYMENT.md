# Deployment (Vercel via GitHub)

## What is prepared

| File | Purpose |
|---|---|
| `.flutter-version` | Pinned Flutter SDK (3.50.1, the version used to build and test) |
| `scripts/vercel_build.sh` | Clones the pinned SDK (shallow), `flutter pub get`, `flutter build web --release` with optional dart-defines |
| `vercel.json` | Build command, `build/web` output, SPA rewrite to `index.html` for GoRouter path URLs, security & cache headers |
| `scripts/serve_web.cjs` | Local production preview with the same SPA fallback |

## Steps

1. Create a GitHub repository and push the **`flutter_app/`** directory (or the whole course folder). `.gitignore`
   excludes `supabase/private/`, `*.local.md`, `.env*`, the cached SDK and build output.
2. In Vercel: *Add New → Project → Import* the repository.
   * **Root Directory:** `flutter_app` (if the repository root is the course folder).
   * Framework preset: *Other*. Build/output settings are read from `vercel.json`.
3. Optional environment variables (public values only): `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`. Without them the
   defaults in `lib/app/config.dart` are used. Never add a service-role key.
4. Deploy. Every push to the production branch triggers a new build; pull requests get preview deployments.
5. In Supabase → Authentication → URL configuration, set **Site URL** to the Vercel production URL and add
   `https://<your-domain>/**` (and `http://localhost:*/**` for development) to **Redirect URLs**. Registration
   confirmation links go to `/login`, password-recovery links to `/reset-password`.

The first build takes ~3–5 minutes (SDK clone + compile); Vercel caches the SDK directory between builds when possible.

## Status

No Vercel or GitHub credentials were available in the implementation session, so **no public deployment has been
created**. The production build was verified locally (`flutter build web --release`, served by `scripts/serve_web.cjs`).
