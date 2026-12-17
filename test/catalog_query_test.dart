import 'package:flutter_test/flutter_test.dart';
import 'package:irx/data/models/catalog_query.dart';
import 'package:irx/data/models/models.dart';

void main() {
  test('round-trips through URL query parameters', () {
    const q = CatalogQuery(
      search: '6205-2RS',
      categorySlug: 'bearings',
      minPrice: 5,
      maxPrice: 50.5,
      conditions: {PartCondition.newPart, PartCondition.used},
      minAvailable: 3,
      maxDistanceKm: 30,
      sort: CatalogSort.priceAsc,
      page: 2,
    );
    final back = CatalogQuery.fromQueryParameters(q.toQueryParameters());
    expect(back.toQueryParameters(), q.toQueryParameters());
    expect(back.conditions, q.conditions);
    expect(back.page, 2);
  });

  test('changing a filter returns to page 1', () {
    const q = CatalogQuery(page: 3);
    expect(q.copyWith(search: 'x').page, 1);
    expect(q.copyWith(page: 4).page, 4);
  });

  test('clearing nullable filters with copyWith', () {
    const q = CatalogQuery(categorySlug: 'pumps', maxDistanceKm: 15);
    final c = q.copyWith(categorySlug: null);
    expect(c.categorySlug, isNull);
    expect(c.maxDistanceKm, 15);
  });

  test('defaults and invalid params are tolerated', () {
    final q = CatalogQuery.fromQueryParameters({'page': '-4', 'sort': 'nope', 'km': 'x'});
    expect(q.page, 1);
    expect(q.sort, CatalogSort.recent);
    expect(q.maxDistanceKm, isNull);
    expect(q.hasFilters, isFalse);
  });

  test('search tokens strip accents and filter-breaking characters', () {
    expect(CatalogQuery.searchTokens('Cornellà  6205,2RS (x)'), ['cornella', '6205', '2rs', 'x']);
    expect(CatalogQuery.searchTokens('%_*'), isEmpty);
  });

  test('page count', () {
    expect(const CatalogPage(items: [], total: 0, query: CatalogQuery()).pageCount, 1);
    expect(const CatalogPage(items: [], total: 70, query: CatalogQuery()).pageCount, 3);
  });
}
