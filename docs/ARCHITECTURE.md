# Architecture

## Overview

```
Flutter Web (GoRouter, ChangeNotifier)  ──supabase_flutter──▶  Supabase
  presentation  → features/*                                  Auth (email/password, recovery)
  state         → SessionController + page controllers        PostgREST → PostgreSQL (RLS on every table)
  data access   → data/repositories/*                         RPC → SECURITY DEFINER functions (lifecycle)
  domain        → data/models/*, core/utils/request_rules     Storage bucket part-images (RLS on objects)
```

There is no custom server. Everything privileged (status transitions, stock reservation, completion, dashboard metrics,
supplier provisioning) runs inside PostgreSQL functions so it is atomic and cannot be bypassed from the client.

## Directory layout (`lib/`)

| Path | Responsibility |
|---|---|
| `main.dart` | Supabase initialisation, path URL strategy, locale data |
| `app/` | `config.dart` (public build config), `app_scope.dart` (dependency container), `router.dart` (routes + guards), `app.dart` |
| `core/theme/` | IRX design tokens (HW1/HW2 palette, spacing, radii) and Material theme |
| `core/widgets/` | Shell/navigation, product card & grid, vector part illustrations, shared states (loading/error/empty), pills, notices |
| `core/utils/` | Formatting (EUR, day-first dates), client-side request rules, error mapping |
| `data/models/` | Immutable domain models and the URL-serialisable `CatalogQuery` |
| `data/repositories/` | All Supabase calls: catalogue, requests, account, supplier inventory/storage |
| `features/auth` | Session controller, login, registration, password recovery/reset |
| `features/marketplace` | Landing page, catalogue (search, filters, sort, pagination, grid/table) |
| `features/part_details` | Listing details and exact-reference matches |
| `features/requests` | Request form, buyer request tracking, shared request card |
| `features/account` | Profile, company, supplier public profile, password |
| `features/supplier` | Dashboard metrics, inventory table, listing editor with photo upload, incoming requests |

## State management decision

Flutter's built-in `ChangeNotifier`/`ListenableBuilder` plus an `InheritedWidget` service container (`AppScope`).

* `SessionController` is the single app-wide state: auth session, profile, supplier record, recovery flag. GoRouter uses it
  as `refreshListenable`, so navigation reacts to sign-in/out instantly.
* Each page owns a small async state (`AsyncData<T>`: loading / data / failure) and calls repositories; widgets never
  call Supabase directly.
* Catalogue filter state is held in the URL (`CatalogQuery` ↔ query parameters): shareable, reload-safe, back-button friendly.

Why not Riverpod/Bloc: the app has one global state object and page-local async loads. The built-in primitives keep the
dependency surface small and are easy for future contributors (and future mobile targets) to follow. If cross-page caching
or optimistic updates become necessary, repositories can be wrapped by Riverpod providers without touching the UI layer.

## Routing and guards

| Route | Access |
|---|---|
| `/`, `/catalogue`, `/parts/:id` | Public (published listings only, enforced by RLS) |
| `/login`, `/register`, `/forgot-password`, `/reset-password` | Public; signed-in users are redirected away (except reset) |
| `/parts/:id/request`, `/account`, `/account/requests` | Signed-in users; others go to `/login?from=…` and return afterwards |
| `/supplier`, `/supplier/inventory[/new|/:id]`, `/supplier/requests` | Users with a supplier record; others go to `/account?denied=supplier` |

While a stored session is restored, protected routes wait on `/loading`. Route guards are UX only: the database rejects
the same operations for unauthorised users (see DATABASE.md).

## Platform independence

Only `main.dart` uses a web-specific API (`usePathUrlStrategy`). Image upload uses `image_picker` (works on web, iOS,
Android). Fonts are loaded with `google_fonts`. Adding mobile targets requires `flutter create --platforms=ios,android .`
and deep-link configuration for password recovery.

## Note on Flutter 3.50 packaging

Flutter 3.50 moved Material into the `material_ui` package; the app imports `package:material_ui/material_ui.dart`.

## Appearance (light / dark)
`IrxColors` in `core/theme/tokens.dart` exposes each colour role as a getter with a light and a dark value; `IrxColors.dark` selects the palette. `ThemeController` (`app/theme_controller.dart`) stores the choice (system / light / dark) in browser storage via `shared_preferences`; the masthead button cycles it. `IrxApp` sets the palette, rebuilds the theme and re-keys `MaterialApp.router` so every widget repaints. Brand panels (masthead, hero, auth panel) use `brandInk`, which stays dark in both modes; text on mint uses `onMint`, and text on green buttons uses `onGreen`.
