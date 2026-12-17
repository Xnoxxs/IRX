import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

class AccountRepository {
  AccountRepository(this._db);
  final SupabaseClient _db;

  Future<UserProfile?> profile(String userId) async {
    final row = await _db.from('users').select().eq('id', userId).maybeSingle();
    return row == null ? null : UserProfile.fromJson(row);
  }

  Future<SupplierSummary?> supplierFor(String userId) async {
    final row = await _db.from('suppliers').select().eq('user_id', userId).maybeSingle();
    return row == null ? null : SupplierSummary.fromJson(row);
  }

  Future<void> updateProfile(String userId, Map<String, dynamic> values) async {
    await _db.from('users').update(values).eq('id', userId);
  }

  Future<void> updateSupplier(String supplierId, Map<String, dynamic> values) async {
    await _db.from('suppliers').update(values).eq('id', supplierId);
  }
}
