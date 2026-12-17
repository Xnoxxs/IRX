import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/config.dart';
import '../models/models.dart';

/// Supplier inventory management. RLS restricts every write to the caller's
/// own supplier record; `quantity_reserved` is not client-writable.
class SupplierRepository {
  SupplierRepository(this._db);
  final SupabaseClient _db;

  String imageUrl(String path) => _db.storage.from(AppConfig.partImagesBucket).getPublicUrl(path);

  Future<SupplierStats> stats() async {
    final res = await _db.rpc('supplier_dashboard_stats');
    return SupplierStats(Map<String, dynamic>.from(res as Map));
  }

  Future<List<Part>> inventory(String supplierId) async {
    final rows = await _db
        .from('parts')
        .select(Part.selectColumns)
        .eq('supplier_id', supplierId)
        .order('updated_at', ascending: false);
    return rows.map((j) => Part.fromJson(j, imageUrl: imageUrl)).toList();
  }

  Future<Part?> byId(String supplierId, String id) async {
    final row = await _db
        .from('parts')
        .select(Part.selectColumns)
        .eq('supplier_id', supplierId)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Part.fromJson(row, imageUrl: imageUrl);
  }

  Future<String> create(String supplierId, Map<String, dynamic> values) async {
    final row = await _db.from('parts').insert({...values, 'supplier_id': supplierId}).select('id').single();
    return row['id'] as String;
  }

  Future<void> update(String id, Map<String, dynamic> values) async {
    final rows = await _db.from('parts').update(values).eq('id', id).select('id');
    if (rows.isEmpty) throw const PostgrestException(message: 'IRX_NOT_FOUND: Listing not found.', code: '42501');
  }

  Future<void> setStatus(String id, ListingStatus status) => update(id, {'status': status.value});

  Future<void> uploadImage({
    required String supplierId,
    required String partId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    int sortOrder = 0,
  }) async {
    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
    final path = '$supplierId/$partId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _db.storage.from(AppConfig.partImagesBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    await _db.from('part_images').insert({'part_id': partId, 'storage_path': path, 'sort_order': sortOrder});
  }

  Future<void> deleteImage(PartImage image) async {
    await _db.from('part_images').delete().eq('id', image.id);
    await _db.storage.from(AppConfig.partImagesBucket).remove([image.storagePath]);
  }
}
