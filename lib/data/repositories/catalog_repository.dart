import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/config.dart';
import '../models/catalog_query.dart';
import '../models/models.dart';

/// Read access to the public marketplace (published listings only; RLS also
/// guarantees that unpublished inventory never reaches other users).
class CatalogRepository {
  CatalogRepository(this._db);
  final SupabaseClient _db;

  List<Category>? _categories;

  String imageUrl(String path) => _db.storage.from(AppConfig.partImagesBucket).getPublicUrl(path);

  Part _part(Map<String, dynamic> j) => Part.fromJson(j, imageUrl: imageUrl);

  Future<List<Category>> categories() async {
    if (_categories != null) return _categories!;
    final rows = await _db.from('categories').select().order('sort_order');
    return _categories = rows.map(Category.fromJson).toList();
  }

  Future<Map<int, int>> publishedCountsByCategory() async {
    final rows = await _db.from('parts').select('category_id').eq('status', 'published');
    final counts = <int, int>{};
    for (final r in rows) {
      final id = r['category_id'] as int;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return counts;
  }

  Future<CatalogPage> search(CatalogQuery q) async {
    final cats = await categories();
    var f = _db.from('parts').select(Part.selectColumns).eq('status', 'published');

    for (final token in CatalogQuery.searchTokens(q.search)) {
      f = f.ilike('search_text', '%$token%');
    }
    if (q.categorySlug != null) {
      final cat = cats.where((c) => c.slug == q.categorySlug).firstOrNull;
      if (cat != null) f = f.eq('category_id', cat.id);
    }
    if (q.minPrice != null) f = f.gte('unit_price', q.minPrice!);
    if (q.maxPrice != null) f = f.lte('unit_price', q.maxPrice!);
    if (q.conditions.isNotEmpty) f = f.inFilter('condition', q.conditions.map((c) => c.value).toList());
    if (q.minAvailable != null) f = f.gte('quantity_available', q.minAvailable!);
    if (q.maxDistanceKm != null) f = f.lte('distance_km', q.maxDistanceKm!);

    final from = (q.page - 1) * CatalogQuery.pageSize;
    final ordered = switch (q.sort) {
      CatalogSort.recent => f.order('created_at', ascending: false),
      CatalogSort.priceAsc => f.order('unit_price', ascending: true),
      CatalogSort.priceDesc => f.order('unit_price', ascending: false),
      CatalogSort.distance => f.order('distance_km', ascending: true, nullsFirst: false),
      CatalogSort.stock => f.order('quantity_available', ascending: false),
    };
    final res = await ordered
        .order('id') // stable tiebreaker keeps pagination deterministic
        .range(from, from + CatalogQuery.pageSize - 1)
        .count(CountOption.exact);
    return CatalogPage(items: res.data.map(_part).toList(), total: res.count, query: q);
  }

  Future<List<Part>> recent({int limit = 8}) async {
    final rows = await _db
        .from('parts')
        .select(Part.selectColumns)
        .eq('status', 'published')
        .gt('quantity_available', 0)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(_part).toList();
  }

  Future<List<Part>> nearby({double maxKm = 15, int limit = 4}) async {
    final rows = await _db
        .from('parts')
        .select(Part.selectColumns)
        .eq('status', 'published')
        .gt('quantity_available', 0)
        .lte('distance_km', maxKm)
        .order('distance_km')
        .limit(limit);
    return rows.map(_part).toList();
  }

  Future<List<({String city, double km, int count})>> pickupLocations() async {
    final rows = await _db.from('parts').select('pickup_city, distance_km').eq('status', 'published');
    final map = <String, ({double km, int count})>{};
    for (final r in rows) {
      final city = r['pickup_city'] as String;
      final km = (r['distance_km'] as num?)?.toDouble() ?? 0;
      final prev = map[city];
      map[city] = (km: km, count: (prev?.count ?? 0) + 1);
    }
    final list = map.entries.map((e) => (city: e.key, km: e.value.km, count: e.value.count)).toList()
      ..sort((a, b) => a.km.compareTo(b.km));
    return list;
  }

  /// Returns null when the listing does not exist or is not visible to the caller.
  Future<Part?> byId(String id) async {
    final row = await _db.from('parts').select(Part.selectColumns).eq('id', id).maybeSingle();
    return row == null ? null : _part(row);
  }

  /// Other published listings with the *identical* normalised reference.
  /// Approximate matches are deliberately never offered as substitutes.
  Future<List<Part>> sameReference(Part part) async {
    final rows = await _db
        .from('parts')
        .select(Part.selectColumns)
        .eq('status', 'published')
        .eq('reference_norm', part.reference.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ''))
        .neq('id', part.id)
        .order('unit_price')
        .limit(6);
    return rows.map(_part).toList();
  }
}
