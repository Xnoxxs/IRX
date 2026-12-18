import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/repositories/account_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/request_repository.dart';
import '../data/repositories/supplier_repository.dart';
import '../features/auth/session_controller.dart';
import 'theme_controller.dart';

/// Dependency container exposed through the widget tree.
///
/// State management decision: Flutter's built-in `ChangeNotifier` +
/// `ListenableBuilder`, with one controller per screen and repositories
/// injected from here. This keeps the dependency surface small and testable
/// without a third-party state library (see docs/ARCHITECTURE.md).
class AppServices {
  AppServices(SupabaseClient db, this.theme)
      : catalog = CatalogRepository(db),
        requests = RequestRepository(db),
        accounts = AccountRepository(db),
        supplier = SupplierRepository(db),
        session = SessionController(db.auth, AccountRepository(db));

  final CatalogRepository catalog;
  final RequestRepository requests;
  final AccountRepository accounts;
  final SupplierRepository supplier;
  final SessionController session;
  final ThemeController theme;
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});
  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}

extension AppScopeX on BuildContext {
  AppServices get services => AppScope.of(this);
}
