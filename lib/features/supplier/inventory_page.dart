import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/irx_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/part_illustration.dart';
import '../../data/models/models.dart';
import 'supplier_nav.dart';

enum _StatusFilter { active, published, draft, outOfStock, archived, all }

extension on _StatusFilter {
  String get label => switch (this) {
        _StatusFilter.active => 'Active',
        _StatusFilter.published => 'Published',
        _StatusFilter.draft => 'Unpublished',
        _StatusFilter.outOfStock => 'Out of stock',
        _StatusFilter.archived => 'Archived',
        _StatusFilter.all => 'All',
      };
  bool test(Part p) => switch (this) {
        _StatusFilter.active => p.status != ListingStatus.archived,
        _StatusFilter.published => p.status == ListingStatus.published,
        _StatusFilter.draft => p.status == ListingStatus.draft,
        _StatusFilter.outOfStock => p.status != ListingStatus.archived && p.quantityAvailable <= 0,
        _StatusFilter.archived => p.status == ListingStatus.archived,
        _StatusFilter.all => true,
      };
}

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  AsyncData<List<Part>> _data = const AsyncData.loading();
  List<Category> _categories = const [];
  final _search = TextEditingController();
  _StatusFilter _status = _StatusFilter.active;
  int? _categoryId;
  String _sort = 'updated';
  String? _busyId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data.isLoading) _load();
  }

  Future<void> _load({bool quiet = false}) async {
    final s = context.services;
    if (!quiet) setState(() => _data = const AsyncData.loading());
    try {
      final cats = await s.catalog.categories();
      final parts = await s.supplier.inventory(s.session.supplier!.id);
      if (mounted) {
        setState(() {
          _categories = cats;
          _data = AsyncData.data(parts);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _data = AsyncData.failure(describeError(e)));
    }
  }

  List<Part> _filtered(List<Part> all) {
    final q = _search.text.trim().toLowerCase();
    final qn = q.replaceAll(RegExp(r'[^a-z0-9]'), '');
    final list = all.where((p) {
      if (!_status.test(p)) return false;
      if (_categoryId != null && p.categoryId != _categoryId) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q) ||
          p.pickupCity.toLowerCase().contains(q) ||
          (qn.isNotEmpty && p.reference.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '').contains(qn));
    }).toList();
    switch (_sort) {
      case 'name':
        list.sort((a, b) => a.name.compareTo(b.name));
      case 'stock':
        list.sort((a, b) => a.quantityAvailable.compareTo(b.quantityAvailable));
      case 'price':
        list.sort((a, b) => b.unitPrice.compareTo(a.unitPrice));
      default:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }
    return list;
  }

  Future<void> _mutate(Part p, Future<void> Function() op, String msg) async {
    setState(() => _busyId = p.id);
    try {
      await op();
      if (mounted) showSnack(context, msg);
    } catch (e) {
      if (mounted) showSnack(context, describeError(e), error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
      await _load(quiet: true);
    }
  }

  Future<void> _quickEdit(Part p) async {
    final qty = TextEditingController(text: '${p.quantityTotal}');
    final price = TextEditingController(text: p.unitPrice.toStringAsFixed(2));
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Stock & price · ${p.reference}'),
        content: Form(
          key: key,
          child: SizedBox(
            width: 380,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (p.quantityReserved > 0) ...[
                Notice(text: '${pluralUnits(p.quantityReserved)} reserved by accepted requests. Physical stock cannot go below this.'),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: qty,
                decoration: const InputDecoration(labelText: 'Physical units in stock (total)'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n < 0) return 'Whole number ≥ 0.';
                  if (n < p.quantityReserved) return 'At least ${p.quantityReserved} (reserved).';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: price,
                decoration: const InputDecoration(labelText: 'Unit price (€ excl. VAT)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                  return (n == null || n < 0) ? 'Enter a valid price.' : null;
                },
              ),
              const SizedBox(height: 8),
              const Text('Price changes do not affect requests already sent; they keep the agreed price.',
                  style: TextStyle(fontSize: 12, color: IrxColors.slate)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => key.currentState!.validate() ? Navigator.pop(c, true) : null, child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      await _mutate(
        p,
        () => context.services.supplier.update(p.id, {
          'quantity_total': int.parse(qty.text),
          'unit_price': double.parse(price.text.replaceAll(',', '.')),
        }),
        'Stock and price updated.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _data.value ?? const <Part>[];
    final list = _filtered(all);
    final narrow = MediaQuery.sizeOf(context).width < 900;
    return PageBody(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SupplierNav(current: '/supplier/inventory'),
        PageHeader(
          title: 'Inventory',
          subtitle: '${all.length} listings in total. Listings with request history are archived, never deleted.',
          actions: [
            FilledButton.icon(
              onPressed: () => context.go('/supplier/inventory/new'),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New listing'),
            ),
          ],
        ),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: narrow ? double.infinity : 340,
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search reference, name, brand, site'),
            ),
          ),
          _Dropdown<int?>(
            value: _categoryId,
            items: {null: 'All categories', for (final c in _categories) c.id: c.name},
            onChanged: (v) => setState(() => _categoryId = v),
          ),
          _Dropdown<String>(
            value: _sort,
            items: const {'updated': 'Recently updated', 'name': 'Name A–Z', 'stock': 'Lowest stock first', 'price': 'Highest price first'},
            onChanged: (v) => setState(() => _sort = v ?? 'updated'),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final f in _StatusFilter.values)
            ChoiceChip(
              label: Text('${f.label} (${all.where(f.test).length})'),
              selected: _status == f,
              onSelected: (_) => setState(() => _status = f),
            ),
        ]),
        const SizedBox(height: IrxSpace.md),
        if (_data.isLoading)
          const LoadingView(label: 'Loading inventory…')
        else if (_data.error != null)
          ErrorView(message: _data.error!, onRetry: _load)
        else if (list.isEmpty)
          SurfaceCard(
            child: MessageView(
              icon: Icons.inventory_2_outlined,
              title: all.isEmpty ? 'No listings yet' : 'No listings match',
              message: all.isEmpty ? 'Add your first surplus part.' : 'Change the search or filters.',
              action: all.isEmpty
                  ? FilledButton(onPressed: () => context.go('/supplier/inventory/new'), child: const Text('New listing'))
                  : null,
            ),
          )
        else
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              if (!narrow) const _HeaderRow(),
              for (final p in list) ...[
                const Divider(),
                _InventoryRow(
                  part: p,
                  narrow: narrow,
                  busy: _busyId == p.id,
                  categoryName: _categories.where((c) => c.id == p.categoryId).firstOrNull?.name ?? '',
                  onEdit: () => context.go('/supplier/inventory/${p.id}'),
                  onQuick: () => _quickEdit(p),
                  onStatus: (s) => _mutate(p, () => context.services.supplier.setStatus(p.id, s), 'Listing ${s.label.toLowerCase()}.'),
                ),
              ],
            ]),
          ),
      ]),
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({required this.value, required this.items, required this.onChanged});
  final T value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: IrxColors.line),
          borderRadius: BorderRadius.circular(IrxRadius.control),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: onChanged,
          ),
        ),
      );
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Expanded(flex: 5, child: MonoLabel('Listing')),
          Expanded(flex: 2, child: MonoLabel('Category')),
          Expanded(flex: 2, child: MonoLabel('Avail. / res. / total')),
          Expanded(flex: 2, child: MonoLabel('Unit price')),
          Expanded(flex: 2, child: MonoLabel('Status')),
          SizedBox(width: 132, child: MonoLabel('Actions')),
        ]),
      );
}

class _InventoryRow extends StatelessWidget {
  const _InventoryRow({
    required this.part,
    required this.narrow,
    required this.busy,
    required this.categoryName,
    required this.onEdit,
    required this.onQuick,
    required this.onStatus,
  });

  final Part part;
  final bool narrow;
  final bool busy;
  final String categoryName;
  final VoidCallback onEdit;
  final VoidCallback onQuick;
  final ValueChanged<ListingStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    final p = part;
    final t = Theme.of(context).textTheme;
    final identity = Row(children: [
      SizedBox(width: 48, height: 48, child: PartIllustration(kind: p.illustration, imageUrl: p.primaryImageUrl)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${p.brand} · ${p.reference}', maxLines: 1, overflow: TextOverflow.ellipsis, style: irxMono(size: 12, color: IrxColors.slate)),
          Text('${p.pickupCity} · updated ${formatDate(p.updatedAt)}', style: t.bodySmall?.copyWith(fontSize: 11)),
        ]),
      ),
    ]);
    final stock = Text.rich(TextSpan(children: [
      TextSpan(
        text: '${p.quantityAvailable}',
        style: TextStyle(fontWeight: FontWeight.w700, color: p.quantityAvailable <= 0 ? IrxColors.danger : IrxColors.ink),
      ),
      TextSpan(text: ' / ${p.quantityReserved} / ${p.quantityTotal}', style: const TextStyle(color: IrxColors.slate)),
    ]));
    final menu = busy
        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(tooltip: 'Edit listing', onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 20)),
            IconButton(tooltip: 'Update stock & price', onPressed: onQuick, icon: const Icon(Icons.exposure_outlined, size: 20)),
            PopupMenuButton<ListingStatus>(
              tooltip: 'Change status',
              onSelected: onStatus,
              itemBuilder: (_) => [
                if (p.status != ListingStatus.published) const PopupMenuItem(value: ListingStatus.published, child: Text('Publish')),
                if (p.status != ListingStatus.draft) const PopupMenuItem(value: ListingStatus.draft, child: Text('Unpublish (draft)')),
                if (p.status != ListingStatus.archived) const PopupMenuItem(value: ListingStatus.archived, child: Text('Archive')),
              ],
            ),
          ]);
    if (narrow) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          identity,
          const SizedBox(height: 8),
          Wrap(spacing: 16, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            ListingStatusPill(p.status),
            stock,
            Text(formatEuro(p.unitPrice), style: const TextStyle(fontWeight: FontWeight.w700)),
            menu,
          ]),
        ]),
      );
    }
    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          Expanded(flex: 5, child: identity),
          Expanded(flex: 2, child: Text(categoryName, style: t.bodySmall)),
          Expanded(flex: 2, child: stock),
          Expanded(flex: 2, child: Text(formatEuro(p.unitPrice), style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: ListingStatusPill(p.status))),
          SizedBox(width: 132, child: menu),
        ]),
      ),
    );
  }
}
