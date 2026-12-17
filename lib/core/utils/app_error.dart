import 'package:supabase_flutter/supabase_flutter.dart';

/// Converts Supabase/PostgREST failures into short, user-facing messages.
/// Server business errors are raised as `IRX_CODE: message`.
String describeError(Object error) {
  if (error is PostgrestException) {
    final m = RegExp(r'IRX_[A-Z_]+:\s*(.*)').firstMatch(error.message);
    if (m != null) return m.group(1)!;
    if (error.code == '42501') return 'You do not have permission to do that.';
    if (error.code == '23514') return 'The values entered break a data rule (for example, stock below reserved units).';
    if (error.code == '23505') return 'That record already exists.';
    return 'The server could not complete the request. Please try again.';
  }
  if (error is AuthException) {
    final msg = error.message.toLowerCase();
    if (msg.contains('invalid login')) return 'Incorrect e-mail or password.';
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'An account with this e-mail already exists. Sign in instead.';
    }
    if (msg.contains('email not confirmed')) return 'Confirm your e-mail address using the link we sent, then sign in.';
    if (msg.contains('password')) return error.message;
    return error.message;
  }
  if (error is StorageException) return 'Image upload failed: ${error.message}';
  final text = error.toString();
  if (text.contains('SocketException') || text.contains('XMLHttpRequest') || text.contains('ClientException')) {
    return 'Network problem. Check your connection and try again.';
  }
  return 'Something went wrong. Please try again.';
}

/// Returns the IRX error code (e.g. `IRX_INSUFFICIENT_STOCK`) when present.
String? irxErrorCode(Object error) {
  if (error is PostgrestException) {
    return RegExp(r'(IRX_[A-Z_]+):').firstMatch(error.message)?.group(1);
  }
  return null;
}
