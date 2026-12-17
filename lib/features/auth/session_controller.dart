import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/models.dart';
import '../../data/repositories/account_repository.dart';

enum SessionStatus { loading, signedOut, signedIn }

/// Single source of truth for authentication state, the user's profile and
/// whether they hold a supplier record. The router listens to it.
class SessionController extends ChangeNotifier {
  SessionController(this._auth, this._accounts) {
    _sub = _auth.onAuthStateChange.listen(_onAuthChange);
    _load(_auth.currentSession);
  }

  final GoTrueClient _auth;
  final AccountRepository _accounts;
  late final StreamSubscription<AuthState> _sub;

  SessionStatus status = SessionStatus.loading;
  UserProfile? profile;
  SupplierSummary? supplier;
  String? loadError;

  /// Set when the user arrives from a password-recovery e-mail link.
  bool passwordRecovery = false;

  User? get user => _auth.currentUser;
  bool get isSignedIn => status == SessionStatus.signedIn;
  bool get isSupplier => supplier != null;

  void _onAuthChange(AuthState state) {
    if (state.event == AuthChangeEvent.passwordRecovery) {
      passwordRecovery = true;
    }
    if (state.event == AuthChangeEvent.signedOut) {
      passwordRecovery = false;
    }
    if (state.event == AuthChangeEvent.tokenRefreshed) return;
    _load(state.session);
  }

  int _generation = 0;

  Future<void> _load(Session? session) async {
    final gen = ++_generation;
    if (session == null) {
      status = SessionStatus.signedOut;
      profile = null;
      supplier = null;
      notifyListeners();
      return;
    }
    try {
      final uid = session.user.id;
      // The profile row is created by a database trigger on sign-up; retry briefly.
      UserProfile? p;
      for (var i = 0; i < 3 && p == null; i++) {
        p = await _accounts.profile(uid);
        if (p == null) await Future<void>.delayed(const Duration(milliseconds: 400));
      }
      final s = await _accounts.supplierFor(uid);
      if (gen != _generation) return;
      profile = p;
      supplier = s;
      loadError = p == null ? 'Your profile could not be loaded.' : null;
    } catch (e) {
      if (gen != _generation) return;
      loadError = 'Your profile could not be loaded.';
    }
    status = SessionStatus.signedIn;
    notifyListeners();
  }

  Future<void> refresh() => _load(_auth.currentSession);

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithPassword(email: email.trim(), password: password);
  }

  /// Returns true when a session was created immediately (e-mail confirmation off).
  Future<bool> register({
    required String email,
    required String password,
    required Map<String, String> profile,
    String? emailRedirectTo,
  }) async {
    final res = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: profile,
      emailRedirectTo: emailRedirectTo,
    );
    return res.session != null;
  }

  Future<void> sendPasswordReset(String email, {String? redirectTo}) =>
      _auth.resetPasswordForEmail(email.trim(), redirectTo: redirectTo);

  Future<void> updatePassword(String newPassword) async {
    await _auth.updateUser(UserAttributes(password: newPassword));
    passwordRecovery = false;
    notifyListeners();
  }

  /// Re-authenticates with the current password before changing it.
  Future<void> changePassword(String current, String next) async {
    final email = user?.email;
    if (email == null) throw const AuthException('Not signed in.');
    await _auth.signInWithPassword(email: email, password: current);
    await updatePassword(next);
  }

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
