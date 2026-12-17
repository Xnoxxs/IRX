import 'models.dart';

enum CatalogSort {
  recent('recent', 'Recently added'),
  priceAsc('price_asc', 'Price: low to high'),
  priceDesc('price_desc', 'Price: high to low'),
  distance('distance', 'Nearest first'),
  stock('stock', 'Most units available');

  const CatalogSort(this.value, this.label);
  final String value;
  final String label;
  static CatalogSort from(String? v) => values.firstWhere((s) => s.value == v, orElse: () => recent);
}

/// Immutable catalogue filter state, serialisable to and from URL query
/// parameters so searches can be shared and survive navigation.
class CatalogQuery {
  const CatalogQuery({
    this.search = '',
    this.categorySlug,
    this.minPrice,
    this.maxPrice,
    this.conditions = const {},
    this.minAvailable,
    this.maxDistanceKm,
    this.sort = CatalogSort.recent,
    this.page = 1,
  });

  static const pageSize = 24;

  final String search;
  final String? categorySlug;
  final double? minPrice;
  final double? maxPrice;
  final Set<PartCondition> conditions;
  final int? minAvailable;
  final double? maxDistanceKm;
  final CatalogSort sort;
  final int page;

  bool get hasFilters =>
      search.trim().isNotEmpty ||
      categorySlug != null ||
      minPrice != null ||
      maxPrice != null ||
      conditions.isNotEmpty ||
      minAvailable != null ||
      maxDistanceKm != null;

  int get activeFilterCount => [
        categorySlug != null,
        minPrice != null || maxPrice != null,
        conditions.isNotEmpty,
        minAvailable != null,
        maxDistanceKm != null,
      ].where((b) => b).length;

  CatalogQuery copyWith({
    String? search,
    Object? categorySlug = _keep,
    Object? minPrice = _keep,
    Object? maxPrice = _keep,
    Set<PartCondition>? conditions,
    Object? minAvailable = _keep,
    Object? maxDistanceKm = _keep,
    CatalogSort? sort,
    int? page,
  }) =>
      CatalogQuery(
        search: search ?? this.search,
        categorySlug: categorySlug == _keep ? this.categorySlug : categorySlug as String?,
        minPrice: minPrice == _keep ? this.minPrice : minPrice as double?,
        maxPrice: maxPrice == _keep ? this.maxPrice : maxPrice as double?,
        conditions: conditions ?? this.conditions,
        minAvailable: minAvailable == _keep ? this.minAvailable : minAvailable as int?,
        maxDistanceKm: maxDistanceKm == _keep ? this.maxDistanceKm : maxDistanceKm as double?,
        sort: sort ?? this.sort,
        // Any filter change returns to page 1 unless a page is given.
        page: page ?? 1,
      );

  static const _keep = Object();

  Map<String, String> toQueryParameters() => {
        if (search.trim().isNotEmpty) 'q': search.trim(),
        'category': ?categorySlug,
        if (minPrice != null) 'min': _fmt(minPrice!),
        if (maxPrice != null) 'max': _fmt(maxPrice!),
        if (conditions.isNotEmpty) 'condition': conditions.map((c) => c.value).join(','),
        if (minAvailable != null) 'qty': '$minAvailable',
        if (maxDistanceKm != null) 'km': _fmt(maxDistanceKm!),
        if (sort != CatalogSort.recent) 'sort': sort.value,
        if (page > 1) 'page': '$page',
      };

  factory CatalogQuery.fromQueryParameters(Map<String, String> p) {
    double? d(String k) => double.tryParse(p[k] ?? '');
    final conds = (p['condition'] ?? '')
        .split(',')
        .where((s) => s.isNotEmpty)
        .map(PartCondition.from)
        .toSet();
    return CatalogQuery(
      search: p['q'] ?? '',
      categorySlug: (p['category']?.isEmpty ?? true) ? null : p['category'],
      minPrice: d('min'),
      maxPrice: d('max'),
      conditions: conds,
      minAvailable: int.tryParse(p['qty'] ?? ''),
      maxDistanceKm: d('km'),
      sort: CatalogSort.from(p['sort']),
      page: (int.tryParse(p['page'] ?? '') ?? 1).clamp(1, 10000),
    );
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  /// Search terms reduced to characters safe inside a PostgREST `or` filter.
  static List<String> searchTokens(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'[àáâä]'), 'a')
      .replaceAll(RegExp(r'[èéêë]'), 'e')
      .replaceAll(RegExp(r'[ìíîï]'), 'i')
      .replaceAll(RegExp(r'[òóôö]'), 'o')
      .replaceAll(RegExp(r'[ùúûü]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll('ñ', 'n')
      .replaceAll(RegExp(r'[^a-z0-9\-/. ]'), ' ')
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .take(6)
      .toList();
}

class CatalogPage {
  const CatalogPage({required this.items, required this.total, required this.query});
  final List<Part> items;
  final int total;
  final CatalogQuery query;
  int get pageCount => total == 0 ? 1 : ((total - 1) ~/ CatalogQuery.pageSize) + 1;
}
