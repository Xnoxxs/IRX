import '../../core/utils/formatters.dart';

double _num(dynamic v) => v == null ? 0 : (v is num ? v.toDouble() : double.parse(v.toString()));
double? _numOrNull(dynamic v) => v == null ? null : _num(v);
DateTime? _ts(dynamic v) => v == null ? null : DateTime.parse(v as String);

enum PartCondition {
  newPart('new', 'New'),
  unusedSurplus('unused_surplus', 'Unused surplus'),
  refurbished('refurbished', 'Refurbished'),
  used('used', 'Used');

  const PartCondition(this.value, this.label);
  final String value;
  final String label;

  static PartCondition from(String v) => values.firstWhere((c) => c.value == v, orElse: () => used);
}

enum ListingStatus {
  draft('draft', 'Unpublished'),
  published('published', 'Published'),
  archived('archived', 'Archived');

  const ListingStatus(this.value, this.label);
  final String value;
  final String label;

  static ListingStatus from(String v) => values.firstWhere((c) => c.value == v, orElse: () => draft);
}

enum RequestStatus {
  pending('pending', 'Pending supplier'),
  accepted('accepted', 'Approved · awaiting payment'),
  confirmed('confirmed', 'Confirmed · paid'),
  declined('declined', 'Declined'),
  withdrawn('withdrawn', 'Withdrawn'),
  completed('completed', 'Exchange completed');

  const RequestStatus(this.value, this.label);
  final String value;
  final String label;

  bool get isOpen => this == pending || this == accepted || this == confirmed;

  /// Withdraw (buyer) and decline (supplier) are allowed only before payment.
  bool get cancellable => this == pending || this == accepted;
  static RequestStatus from(String v) => values.firstWhere((c) => c.value == v, orElse: () => pending);
}

class Category {
  const Category({required this.id, required this.slug, required this.name, required this.icon});
  final int id;
  final String slug;
  final String name;
  final String icon;

  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(id: j['id'] as int, slug: j['slug'] as String, name: j['name'] as String, icon: j['icon'] as String);
}

class SupplierSummary {
  const SupplierSummary({
    required this.id,
    required this.businessName,
    required this.city,
    this.description,
    this.address,
    this.publicPhone,
    this.publicEmail,
    this.website,
    this.userId,
  });
  final String id;
  final String businessName;
  final String city;
  final String? description;
  final String? address;
  final String? publicPhone;
  final String? publicEmail;
  final String? website;
  final String? userId;

  factory SupplierSummary.fromJson(Map<String, dynamic> j) => SupplierSummary(
        id: j['id'] as String,
        businessName: j['business_name'] as String,
        city: j['city'] as String,
        description: j['description'] as String?,
        address: j['address'] as String?,
        publicPhone: j['public_phone'] as String?,
        publicEmail: j['public_email'] as String?,
        website: j['website'] as String?,
        userId: j['user_id'] as String?,
      );
}

class PartImage {
  const PartImage({required this.id, required this.storagePath, required this.url, this.altText});
  final String id;
  final String storagePath;
  final String url;
  final String? altText;
}

class Part {
  const Part({
    required this.id,
    required this.supplierId,
    required this.categoryId,
    required this.name,
    required this.brand,
    required this.reference,
    required this.description,
    required this.specs,
    required this.condition,
    required this.quantityTotal,
    required this.quantityReserved,
    required this.unitPrice,
    required this.pickupCity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.pickupAddress,
    this.distanceKm,
    this.illustration,
    this.category,
    this.supplier,
    this.images = const [],
  });

  final String id;
  final String supplierId;
  final int categoryId;
  final String name;
  final String brand;
  final String reference;
  final String description;
  final Map<String, String> specs;
  final PartCondition condition;
  final int quantityTotal;
  final int quantityReserved;
  final double unitPrice;
  final String pickupCity;
  final String? pickupAddress;
  final double? distanceKm;
  final ListingStatus status;
  final String? illustration;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Category? category;
  final SupplierSummary? supplier;
  final List<PartImage> images;

  int get quantityAvailable => quantityTotal - quantityReserved;
  bool get inStock => quantityAvailable > 0;
  String? get primaryImageUrl => images.isEmpty ? null : images.first.url;

  static const selectColumns =
      '*, category:categories(id, slug, name, icon), supplier:suppliers(id, business_name, city, description, address, public_phone, public_email, website), part_images(id, storage_path, alt_text, sort_order)';

  factory Part.fromJson(Map<String, dynamic> j, {required String Function(String path) imageUrl}) {
    final rawSpecs = (j['specs'] as Map?) ?? const {};
    final imgs = ((j['part_images'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .toList()
      ..sort((a, b) => (a['sort_order'] as int).compareTo(b['sort_order'] as int));
    return Part(
      id: j['id'] as String,
      supplierId: j['supplier_id'] as String,
      categoryId: j['category_id'] as int,
      name: j['name'] as String,
      brand: j['brand'] as String,
      reference: j['reference'] as String,
      description: (j['description'] as String?) ?? '',
      specs: rawSpecs.map((k, v) => MapEntry(k.toString(), v.toString())),
      condition: PartCondition.from(j['condition'] as String),
      quantityTotal: j['quantity_total'] as int,
      quantityReserved: j['quantity_reserved'] as int,
      unitPrice: _num(j['unit_price']),
      pickupCity: j['pickup_city'] as String,
      pickupAddress: j['pickup_address'] as String?,
      distanceKm: _numOrNull(j['distance_km']),
      status: ListingStatus.from(j['status'] as String),
      illustration: j['illustration'] as String?,
      createdAt: DateTime.parse(j['created_at'] as String),
      updatedAt: DateTime.parse(j['updated_at'] as String),
      category: j['category'] == null ? null : Category.fromJson(j['category'] as Map<String, dynamic>),
      supplier: j['supplier'] == null ? null : SupplierSummary.fromJson(j['supplier'] as Map<String, dynamic>),
      images: imgs
          .map((m) => PartImage(
                id: m['id'] as String,
                storagePath: m['storage_path'] as String,
                url: imageUrl(m['storage_path'] as String),
                altText: m['alt_text'] as String?,
              ))
          .toList(),
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.jobTitle,
    this.companyName,
    this.companyCity,
    this.companyTaxId,
  });

  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? jobTitle;
  final String? companyName;
  final String? companyCity;
  final String? companyTaxId;

  String get fullName {
    final n = '$firstName $lastName'.trim();
    return n.isEmpty ? email : n;
  }

  String get initials {
    final parts = [firstName, lastName].where((s) => s.isNotEmpty).map((s) => s[0]).join();
    return parts.isEmpty ? (email.isEmpty ? '?' : email[0].toUpperCase()) : parts.toUpperCase();
  }

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: j['id'] as String,
        email: (j['email'] as String?) ?? '',
        firstName: (j['first_name'] as String?) ?? '',
        lastName: (j['last_name'] as String?) ?? '',
        phone: j['phone'] as String?,
        jobTitle: j['job_title'] as String?,
        companyName: j['company_name'] as String?,
        companyCity: j['company_city'] as String?,
        companyTaxId: j['company_tax_id'] as String?,
      );
}

class RequestEvent {
  const RequestEvent({required this.event, required this.actorRole, required this.createdAt, this.note});
  final String event;
  final String actorRole;
  final DateTime createdAt;
  final String? note;

  String get label => switch (event) {
        'created' => 'Request sent by buyer',
        'accepted' => 'Approved by supplier · units reserved',
        'paid' => 'Paid by buyer (demo) · request confirmed',
        'declined' => 'Declined by supplier',
        'withdrawn' => 'Withdrawn by buyer',
        'buyer_confirmed' => 'Buyer confirmed handover',
        'supplier_confirmed' => 'Supplier confirmed handover',
        'completed' => 'Exchange completed · stock deducted',
        _ => event,
      };
}

class AvailabilityRequest {
  const AvailabilityRequest({
    required this.id,
    required this.number,
    required this.buyerId,
    required this.partId,
    required this.supplierId,
    required this.quantity,
    required this.pickupDate,
    required this.status,
    required this.partName,
    required this.reference,
    required this.brand,
    required this.condition,
    required this.unitPrice,
    required this.subtotal,
    required this.pickupCity,
    required this.createdAt,
    this.buyerNote,
    this.supplierNote,
    this.respondedAt,
    this.buyerConfirmedAt,
    this.supplierConfirmedAt,
    this.paidAt,
    this.paymentReference,
    this.completedAt,
    this.withdrawnAt,
    this.buyer,
    this.supplierName,
    this.partIllustration,
    this.events = const [],
  });

  final String id;
  final int number;
  final String buyerId;
  final String partId;
  final String supplierId;
  final int quantity;
  final DateTime pickupDate;
  final RequestStatus status;
  final String partName;
  final String reference;
  final String brand;
  final PartCondition condition;
  final double unitPrice;
  final double subtotal;
  final String pickupCity;
  final DateTime createdAt;
  final String? buyerNote;
  final String? supplierNote;
  final DateTime? respondedAt;
  final DateTime? buyerConfirmedAt;
  final DateTime? supplierConfirmedAt;
  final DateTime? paidAt;
  final String? paymentReference;
  final DateTime? completedAt;
  final DateTime? withdrawnAt;
  final UserProfile? buyer;
  final String? supplierName;
  final String? partIllustration;
  final List<RequestEvent> events;

  String get displayNumber => 'IRX-${number.toString().padLeft(5, '0')}';

  static const buyerSelect =
      '*, part:parts(illustration), supplier:suppliers(business_name), request_events(event, actor_role, note, created_at)';
  static const supplierSelect =
      '*, part:parts(illustration), buyer:users(id, email, first_name, last_name, phone, job_title, company_name, company_city), request_events(event, actor_role, note, created_at)';

  factory AvailabilityRequest.fromJson(Map<String, dynamic> j) {
    final events = ((j['request_events'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((e) => RequestEvent(
              event: e['event'] as String,
              actorRole: e['actor_role'] as String,
              note: e['note'] as String?,
              createdAt: DateTime.parse(e['created_at'] as String),
            ))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return AvailabilityRequest(
      id: j['id'] as String,
      number: j['request_number'] as int,
      buyerId: j['buyer_id'] as String,
      partId: j['part_id'] as String,
      supplierId: j['supplier_id'] as String,
      quantity: j['quantity'] as int,
      pickupDate: parseDateOnly(j['pickup_date'] as String),
      status: RequestStatus.from(j['status'] as String),
      partName: j['part_name_snapshot'] as String,
      reference: j['reference_snapshot'] as String,
      brand: j['brand_snapshot'] as String,
      condition: PartCondition.from(j['condition_snapshot'] as String),
      unitPrice: _num(j['unit_price_snapshot']),
      subtotal: _num(j['subtotal']),
      pickupCity: j['pickup_city_snapshot'] as String,
      createdAt: DateTime.parse(j['created_at'] as String),
      buyerNote: j['buyer_note'] as String?,
      supplierNote: j['supplier_note'] as String?,
      respondedAt: _ts(j['responded_at']),
      buyerConfirmedAt: _ts(j['buyer_confirmed_at']),
      supplierConfirmedAt: _ts(j['supplier_confirmed_at']),
      paidAt: _ts(j['paid_at']),
      paymentReference: j['payment_reference'] as String?,
      completedAt: _ts(j['completed_at']),
      withdrawnAt: _ts(j['withdrawn_at']),
      buyer: j['buyer'] == null ? null : UserProfile.fromJson(j['buyer'] as Map<String, dynamic>),
      supplierName: (j['supplier'] as Map?)?['business_name'] as String?,
      partIllustration: (j['part'] as Map?)?['illustration'] as String?,
      events: events,
    );
  }
}

class SupplierStats {
  const SupplierStats(this.raw);
  final Map<String, dynamic> raw;
  int _i(String k) => (raw[k] as num?)?.toInt() ?? 0;
  int get totalListings => _i('total_listings');
  int get published => _i('published_listings');
  int get unpublished => _i('unpublished_listings');
  int get archived => _i('archived_listings');
  int get outOfStock => _i('out_of_stock');
  int get pendingRequests => _i('pending_requests');
  int get acceptedRequests => _i('accepted_requests');
  int get confirmedRequests => _i('confirmed_requests');
  int get completedExchanges => _i('completed_exchanges');
  int get completedThisMonth => _i('completed_this_month');
  double get inventoryValue => _num(raw['inventory_value']);
}
