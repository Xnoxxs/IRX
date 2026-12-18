import 'package:flutter_test/flutter_test.dart';
import 'package:irx/data/models/models.dart';

void main() {
  test('parses a part row with embedded relations', () {
    final p = Part.fromJson({
      'id': 'p1',
      'supplier_id': 's1',
      'category_id': 1,
      'name': 'Deep groove ball bearing',
      'brand': 'SKF',
      'reference': '6205-2RS',
      'description': 'x',
      'specs': {'Bore': '25 mm'},
      'condition': 'new',
      'quantity_total': 8,
      'quantity_reserved': 3,
      'unit_price': 12.5,
      'pickup_city': 'Cornellà de Llobregat',
      'distance_km': '12.0',
      'status': 'published',
      'created_at': '2026-12-01T10:00:00Z',
      'updated_at': '2026-12-02T10:00:00Z',
      'category': {'id': 1, 'slug': 'bearings', 'name': 'Bearings', 'icon': 'bearing'},
      'supplier': {'id': 's1', 'business_name': 'Recanvis', 'city': 'Sabadell'},
      'part_images': [
        {'id': 'b', 'storage_path': 's1/p1/b.jpg', 'sort_order': 1},
        {'id': 'a', 'storage_path': 's1/p1/a.jpg', 'sort_order': 0},
      ],
    }, imageUrl: (path) => 'https://cdn/$path');
    expect(p.quantityAvailable, 5);
    expect(p.distanceKm, 12.0);
    expect(p.primaryImageUrl, 'https://cdn/s1/p1/a.jpg');
    expect(p.category!.slug, 'bearings');
    expect(p.condition, PartCondition.newPart);
  });

  test('parses a request with snapshots and ordered events', () {
    final r = AvailabilityRequest.fromJson({
      'id': 'r1',
      'request_number': 7,
      'buyer_id': 'u1',
      'part_id': 'p1',
      'supplier_id': 's1',
      'quantity': 3,
      'pickup_date': '2026-12-18',
      'status': 'confirmed',
      'part_name_snapshot': 'Bearing',
      'reference_snapshot': '6205-2RS',
      'brand_snapshot': 'SKF',
      'condition_snapshot': 'new',
      'unit_price_snapshot': '12.50',
      'subtotal': '37.50',
      'pickup_city_snapshot': 'Cornellà',
      'created_at': '2026-12-17T08:00:00Z',
      'paid_at': '2026-12-18T09:00:00Z',
      'payment_reference': 'DEMO-00007-261218090000',
      'request_events': [
        {'event': 'accepted', 'actor_role': 'supplier', 'created_at': '2026-12-17T09:00:00Z'},
        {'event': 'created', 'actor_role': 'buyer', 'created_at': '2026-12-17T08:00:00Z'},
      ],
    });
    expect(r.displayNumber, 'IRX-00007');
    expect(r.pickupDate, DateTime(2026, 12, 18));
    expect(r.subtotal, 37.5);
    expect(r.status.isOpen, isTrue);
    expect(r.status, RequestStatus.confirmed);
    expect(r.status.cancellable, isFalse);
    expect(r.paidAt, isNotNull);
    expect(r.paymentReference, startsWith('DEMO-'));
    expect(RequestStatus.accepted.cancellable, isTrue);
    expect(r.events.first.event, 'created');
  });

  test('profile initials and name fallbacks', () {
    final u = UserProfile.fromJson({'id': 'u', 'email': 'a@b.c', 'first_name': '', 'last_name': ''});
    expect(u.fullName, 'a@b.c');
    expect(u.initials, 'A');
  });
}
