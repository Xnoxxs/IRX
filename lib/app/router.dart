import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/app_shell.dart';
import '../data/models/catalog_query.dart';
import '../features/account/account_page.dart';
import '../features/auth/auth_pages.dart';
import '../features/auth/session_controller.dart';
import '../features/marketplace/catalog_page.dart';
import '../features/marketplace/home_page.dart';
import '../features/part_details/part_details_page.dart';
import '../features/requests/my_requests_page.dart';
import '../features/requests/request_form_page.dart';
import '../features/supplier/incoming_requests_page.dart';
import '../features/supplier/inventory_page.dart';
import '../features/supplier/part_editor_page.dart';
import '../features/supplier/supplier_dashboard_page.dart';

const _authRoutes = {'/login', '/register', '/forgot-password'};

bool _needsAuth(String path) =>
    path.startsWith('/account') || path.startsWith('/supplier') || path.endsWith('/request');

GoRouter buildRouter(SessionController session) {
  return GoRouter(
    refreshListenable: session,
    initialLocation: '/',
    redirect: (context, state) {
      final path = state.uri.path;
      if (session.status == SessionStatus.loading) {
        return _needsAuth(path) ? '/loading?from=${Uri.encodeComponent(state.uri.toString())}' : null;
      }
      if (path == '/loading') {
        final from = state.uri.queryParameters['from'];
        return from ?? '/';
      }
      if (session.passwordRecovery && path != '/reset-password') return '/reset-password';
      final signedIn = session.isSignedIn;
      if (!signedIn && _needsAuth(path)) {
        return '/login?from=${Uri.encodeComponent(state.uri.toString())}';
      }
      // After signing in or registering, always land on the marketplace home.
      if (signedIn && _authRoutes.contains(path)) return '/';
      // Frontend guard only; the database rejects supplier operations for
      // non-suppliers regardless of navigation.
      if (signedIn && path.startsWith('/supplier') && !session.isSupplier) return '/account?denied=supplier';
      return null;
    },
    routes: [
      GoRoute(path: '/loading', builder: (_, _) => const LoadingPage()),
      GoRoute(path: '/login', builder: (_, s) => LoginPage(from: s.uri.queryParameters['from'])),
      GoRoute(path: '/register', builder: (_, s) => RegisterPage(from: s.uri.queryParameters['from'])),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordPage()),
      GoRoute(path: '/reset-password', builder: (_, _) => const ResetPasswordPage()),
      ShellRoute(
        builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/', pageBuilder: (_, s) => _page(s, const HomePage())),
          GoRoute(
            path: '/catalogue',
            pageBuilder: (_, s) => _page(s, CatalogScreen(query: CatalogQuery.fromQueryParameters(s.uri.queryParameters))),
          ),
          GoRoute(
            path: '/parts/:id',
            pageBuilder: (_, s) => _page(s, PartDetailsPage(partId: s.pathParameters['id']!)),
            routes: [
              GoRoute(
                path: 'request',
                pageBuilder: (_, s) => _page(s, RequestFormPage(partId: s.pathParameters['id']!)),
              ),
            ],
          ),
          GoRoute(
            path: '/account',
            pageBuilder: (_, s) => _page(s, AccountPage(supplierDenied: s.uri.queryParameters['denied'] == 'supplier')),
          ),
          GoRoute(
            path: '/account/requests',
            pageBuilder: (_, s) => _page(s, MyRequestsPage(highlightId: s.uri.queryParameters['new'])),
          ),
          GoRoute(path: '/supplier', pageBuilder: (_, s) => _page(s, const SupplierDashboardPage())),
          GoRoute(path: '/supplier/inventory', pageBuilder: (_, s) => _page(s, const InventoryPage())),
          GoRoute(path: '/supplier/inventory/new', pageBuilder: (_, s) => _page(s, const PartEditorPage())),
          GoRoute(
            path: '/supplier/inventory/:id',
            pageBuilder: (_, s) => _page(s, PartEditorPage(partId: s.pathParameters['id'])),
          ),
          GoRoute(path: '/supplier/requests', pageBuilder: (_, s) => _page(s, const IncomingRequestsPage())),
        ],
      ),
    ],
    errorBuilder: (context, state) => const NotFoundPage(),
  );
}

Page<void> _page(GoRouterState s, Widget child) => NoTransitionPage(key: s.pageKey, child: child);
