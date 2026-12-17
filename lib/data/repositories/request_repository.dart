import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/formatters.dart';
import '../models/models.dart';

/// Availability requests. Every state change goes through a server-side
/// PostgreSQL function that validates ownership, transitions and stock.
class RequestRepository {
  RequestRepository(this._db);
  final SupabaseClient _db;

  Future<AvailabilityRequest> create({
    required String partId,
    required int quantity,
    required DateTime pickupDate,
    required String referenceConfirmation,
    String? note,
  }) async {
    final row = await _db.rpc('create_availability_request', params: {
      'p_part_id': partId,
      'p_quantity': quantity,
      'p_pickup_date': toDateOnly(pickupDate),
      'p_reference_confirmation': referenceConfirmation,
      'p_buyer_note': (note?.trim().isEmpty ?? true) ? null : note!.trim(),
    });
    return byIdForBuyer((row as Map<String, dynamic>)['id'] as String);
  }

  Future<List<AvailabilityRequest>> mine() async {
    final uid = _db.auth.currentUser!.id;
    final rows = await _db
        .from('availability_requests')
        .select(AvailabilityRequest.buyerSelect)
        .eq('buyer_id', uid)
        .order('created_at', ascending: false);
    return rows.map(AvailabilityRequest.fromJson).toList();
  }

  Future<AvailabilityRequest> byIdForBuyer(String id) async {
    final row = await _db.from('availability_requests').select(AvailabilityRequest.buyerSelect).eq('id', id).single();
    return AvailabilityRequest.fromJson(row);
  }

  /// The buyer's open request on a listing, if any (one is allowed at a time).
  Future<AvailabilityRequest?> openRequestFor(String partId) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _db
        .from('availability_requests')
        .select(AvailabilityRequest.buyerSelect)
        .eq('buyer_id', uid)
        .eq('part_id', partId)
        .inFilter('status', ['pending', 'accepted'])
        .maybeSingle();
    return row == null ? null : AvailabilityRequest.fromJson(row);
  }

  Future<List<AvailabilityRequest>> incoming(String supplierId) async {
    final rows = await _db
        .from('availability_requests')
        .select(AvailabilityRequest.supplierSelect)
        .eq('supplier_id', supplierId)
        .order('created_at', ascending: false);
    return rows.map(AvailabilityRequest.fromJson).toList();
  }

  Future<void> withdraw(String id) => _db.rpc('withdraw_availability_request', params: {'p_request_id': id});

  Future<void> respond(String id, {required bool accept, String? note}) => _db.rpc(
        'respond_to_availability_request',
        params: {'p_request_id': id, 'p_accept': accept, 'p_note': note},
      );

  Future<void> confirmExchange(String id) => _db.rpc('confirm_exchange', params: {'p_request_id': id});
}
