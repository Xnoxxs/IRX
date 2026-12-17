import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/irx_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/part_illustration.dart';
import '../../data/models/models.dart';
import 'supplier_nav.dart';

const _illustrations = {
  'bearing': 'Bearing',
  'belt': 'Belt',
  'pulley': 'Pulley',
  'motor': 'Motor',
  'pump': 'Pump',
  'valve': 'Valve',
  'hydraulic': 'Hydraulic cylinder',
  'cylinder': 'Pneumatic cylinder',
  'sensor': 'Sensor',
  'electrical': 'Electrical device',
  'fastener': 'Fastener',
  'gear': 'Gear',
  'chain': 'Chain',
  'coupling': 'Coupling',
  'shaft': 'Shaft',
};

/// Create or edit a listing. Images can be added once the listing exists.
class PartEditorPage extends StatefulWidget {
  const PartEditorPage({super.key, this.partId});
  final String? partId;

  @override
  State<PartEditorPage> createState() => _PartEditorPageState();
}

class _PartEditorPageState extends State<PartEditorPage> {
  final _form = GlobalKey<FormState>();
  bool _loading = true;
  String? _loadError;
  Part? _part;
  List<Category> _categories = const [];

  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _reference = TextEditingController();
  final _description = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _price = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _distance = TextEditingController();
  int? _categoryId;
  PartCondition _condition = PartCondition.newPart;
  ListingStatus _status = ListingStatus.draft;
  String _illustration = 'gear';
  final List<(TextEditingController, TextEditingController)> _specs = [];
  bool _saving = false;
  bool _uploading = false;

  bool get _isNew => widget.partId == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _loadError == null && _categories.isEmpty) _load();
  }

  Future<void> _load() async {
    final s = context.services;
    try {
      _categories = await s.catalog.categories();
      if (!_isNew) {
        final p = await s.supplier.byId(s.session.supplier!.id, widget.partId!);
        if (p == null) {
          setState(() {
            _loadError = 'Listing not found in your inventory.';
            _loading = false;
          });
          return;
        }
        _fill(p);
      } else {
        _city.text = s.session.supplier?.city ?? '';
        _specs.add((TextEditingController(), TextEditingController()));
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = describeError(e);
          _loading = false;
        });
      }
    }
  }

  void _fill(Part p) {
    _part = p;
    _name.text = p.name;
    _brand.text = p.brand;
    _reference.text = p.reference;
    _description.text = p.description.replaceAll(' Fictional demonstration listing.', '');
    _qty.text = '${p.quantityTotal}';
    _price.text = p.unitPrice.toStringAsFixed(2);
    _city.text = p.pickupCity;
    _address.text = p.pickupAddress ?? '';
    _distance.text = p.distanceKm?.toString() ?? '';
    _categoryId = p.categoryId;
    _condition = p.condition;
    _status = p.status;
    _illustration = p.illustration ?? 'gear';
    _specs
      ..clear()
      ..addAll(p.specs.entries.map((e) => (TextEditingController(text: e.key), TextEditingController(text: e.value))));
  }

  Map<String, dynamic> _values() => {
        'category_id': _categoryId,
        'name': _name.text.trim(),
        'brand': _brand.text.trim(),
        'reference': _reference.text.trim(),
        'description': _description.text.trim(),
        'specs': {
          for (final (k, v) in _specs)
            if (k.text.trim().isNotEmpty && v.text.trim().isNotEmpty) k.text.trim(): v.text.trim(),
        },
        'condition': _condition.value,
        'quantity_total': int.parse(_qty.text.trim()),
        'unit_price': double.parse(_price.text.trim().replaceAll(',', '.')),
        'pickup_city': _city.text.trim(),
        'pickup_address': _address.text.trim().isEmpty ? null : _address.text.trim(),
        'distance_km': double.tryParse(_distance.text.trim().replaceAll(',', '.')),
        'status': _status.value,
        'illustration': _illustration,
      };

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final s = context.services;
    try {
      if (_isNew) {
        final id = await s.supplier.create(s.session.supplier!.id, _values());
        if (!mounted) return;
        showSnack(context, 'Listing created. You can now add photos.');
        context.go('/supplier/inventory/$id');
      } else {
        await s.supplier.update(_part!.id, _values());
        final fresh = await s.supplier.byId(s.session.supplier!.id, _part!.id);
        if (!mounted) return;
        setState(() => _fill(fresh!));
        showSnack(context, 'Listing saved.');
      }
    } catch (e) {
      if (mounted) showSnack(context, describeError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addImage() async {
    final s = context.services;
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      if (mounted) showSnack(context, 'Images must be 5 MB or smaller.', error: true);
      return;
    }
    final mime = file.mimeType ??
        (file.name.toLowerCase().endsWith('.png')
            ? 'image/png'
            : file.name.toLowerCase().endsWith('.webp')
                ? 'image/webp'
                : 'image/jpeg');
    if (!{'image/jpeg', 'image/png', 'image/webp'}.contains(mime)) {
      if (mounted) showSnack(context, 'Use a JPEG, PNG or WebP image.', error: true);
      return;
    }
    setState(() => _uploading = true);
    try {
      await s.supplier.uploadImage(
        supplierId: s.session.supplier!.id,
        partId: _part!.id,
        bytes: bytes,
        fileName: file.name,
        contentType: mime,
        sortOrder: _part!.images.length,
      );
      final fresh = await s.supplier.byId(s.session.supplier!.id, _part!.id);
      if (mounted) {
        setState(() => _part = fresh);
        showSnack(context, 'Photo uploaded.');
      }
    } catch (e) {
      if (mounted) showSnack(context, describeError(e), error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removeImage(PartImage img) async {
    final s = context.services;
    final ok = await confirmDialog(context, title: 'Remove photo?', message: 'The photo will be deleted from storage.', confirmLabel: 'Remove', destructive: true);
    if (!ok) return;
    try {
      await s.supplier.deleteImage(img);
      final fresh = await s.supplier.byId(s.session.supplier!.id, _part!.id);
      if (mounted) setState(() => _part = fresh);
    } catch (e) {
      if (mounted) showSnack(context, describeError(e), error: true);
    }
  }

  String? _req(String? v) => (v?.trim().isEmpty ?? true) ? 'Required.' : null;

  @override
  Widget build(BuildContext context) {
    if (_loading) return const PageBody(child: LoadingView());
    if (_loadError != null) {
      return PageBody(
        child: MessageView(
          icon: Icons.inventory_2_outlined,
          title: 'Cannot open listing',
          message: _loadError,
          action: FilledButton(onPressed: () => context.go('/supplier/inventory'), child: const Text('Back to inventory')),
        ),
      );
    }
    final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;
    final t = Theme.of(context).textTheme;
    Widget pair(Widget a, Widget b) => wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)])
        : Column(children: [a, const SizedBox(height: 12), b]);

    final identity = SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Part identity', style: t.titleLarge),
        const SizedBox(height: IrxSpace.md),
        TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Part name', hintText: 'e.g. Deep groove ball bearing'), validator: _req),
        const SizedBox(height: 12),
        pair(
          TextFormField(controller: _brand, decoration: const InputDecoration(labelText: 'Manufacturer / brand'), validator: _req),
          TextFormField(
            controller: _reference,
            style: irxMono(size: 14),
            decoration: const InputDecoration(labelText: 'Exact manufacturer reference', helperText: 'Include every suffix, e.g. 6205-2RS/C3'),
            validator: _req,
          ),
        ),
        const SizedBox(height: 12),
        pair(
          DropdownButtonFormField<int>(
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [for (final c in _categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
            onChanged: (v) => setState(() {
              _categoryId = v;
              final icon = _categories.where((c) => c.id == v).firstOrNull?.icon;
              if (icon != null && _illustrations.containsKey(icon)) _illustration = icon;
            }),
            validator: (v) => v == null ? 'Choose a category.' : null,
          ),
          DropdownButtonFormField<PartCondition>(
            initialValue: _condition,
            decoration: const InputDecoration(labelText: 'Condition'),
            items: [for (final c in PartCondition.values) DropdownMenuItem(value: c, child: Text(c.label))],
            onChanged: (v) => setState(() => _condition = v ?? _condition),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _description,
          maxLines: 4,
          maxLength: 4000,
          decoration: const InputDecoration(labelText: 'Description', hintText: 'Origin of the surplus, packaging, storage, test results…'),
        ),
      ]),
    );

    final specs = SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Technical specifications', style: t.titleLarge),
        Text('Key dimensions and ratings buyers use to verify fit.', style: t.bodySmall),
        const SizedBox(height: IrxSpace.md),
        for (var i = 0; i < _specs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(flex: 2, child: TextField(controller: _specs[i].$1, decoration: const InputDecoration(hintText: 'Property (e.g. Bore)'))),
              const SizedBox(width: 8),
              Expanded(flex: 3, child: TextField(controller: _specs[i].$2, decoration: const InputDecoration(hintText: 'Value (e.g. 25 mm)'))),
              IconButton(tooltip: 'Remove', onPressed: () => setState(() => _specs.removeAt(i)), icon: const Icon(Icons.close)),
            ]),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _specs.add((TextEditingController(), TextEditingController()))),
            icon: const Icon(Icons.add),
            label: const Text('Add specification'),
          ),
        ),
      ]),
    );

    final stock = SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Stock, price & publication', style: t.titleLarge),
        const SizedBox(height: IrxSpace.md),
        if (_part != null && _part!.quantityReserved > 0) ...[
          Notice(text: '${_part!.quantityReserved} units are reserved by accepted requests; total stock cannot go below that.'),
          const SizedBox(height: 12),
        ],
        pair(
          TextFormField(
            controller: _qty,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Physical units in stock', suffixText: 'units'),
            validator: (v) {
              final n = int.tryParse(v?.trim() ?? '');
              if (n == null || n < 0) return 'Whole number ≥ 0.';
              if (_part != null && n < _part!.quantityReserved) return 'At least ${_part!.quantityReserved} (reserved).';
              return null;
            },
          ),
          TextFormField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Unit price excl. VAT', prefixText: '€ '),
            validator: (v) {
              final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
              if (n == null || n < 0) return 'Enter a valid price.';
              if (n > 1000000) return 'Too high.';
              return null;
            },
          ),
        ),
        const SizedBox(height: IrxSpace.md),
        const MonoLabel('Publication'),
        const SizedBox(height: 8),
        SegmentedButton<ListingStatus>(
          segments: [for (final s in ListingStatus.values) ButtonSegment(value: s, label: Text(s.label))],
          selected: {_status},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _status = s.first),
        ),
        const SizedBox(height: 6),
        Text(
          switch (_status) {
            ListingStatus.published => 'Visible to every marketplace visitor.',
            ListingStatus.draft => 'Hidden from buyers. Only you can see it.',
            ListingStatus.archived => 'Retired. Kept for request history; hidden from buyers.',
          },
          style: t.bodySmall,
        ),
      ]),
    );

    final location = SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Pickup location', style: t.titleLarge),
        const SizedBox(height: IrxSpace.md),
        TextFormField(controller: _city, decoration: const InputDecoration(labelText: 'Town / city'), validator: _req),
        const SizedBox(height: 12),
        TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Pickup address (optional)')),
        const SizedBox(height: 12),
        TextFormField(
          controller: _distance,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Road distance from Barcelona centre (km)', helperText: 'Used by the distance filter and sorting.'),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return null;
            final n = double.tryParse(v.trim().replaceAll(',', '.'));
            return (n == null || n < 0 || n > 9999) ? 'Enter a distance in km.' : null;
          },
        ),
      ]),
    );

    final media = SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Photos', style: t.titleLarge),
        const SizedBox(height: 4),
        Text('JPEG, PNG or WebP up to 5 MB. Without a photo, the illustration below is shown.', style: t.bodySmall),
        const SizedBox(height: IrxSpace.md),
        if (_part == null)
          const Notice(text: 'Save the listing first, then add photos.')
        else ...[
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final img in _part!.images)
              Stack(children: [
                SizedBox(width: 110, height: 80, child: PartIllustration(kind: _illustration, imageUrl: img.url)),
                Positioned(
                  right: 2,
                  top: 2,
                  child: IconButton.filled(
                    tooltip: 'Remove photo',
                    style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: IrxColors.danger, minimumSize: const Size(28, 28)),
                    iconSize: 16,
                    onPressed: () => _removeImage(img),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              ]),
            InkWell(
              onTap: _uploading ? null : _addImage,
              child: Container(
                width: 110,
                height: 80,
                decoration: BoxDecoration(
                  border: Border.all(color: IrxColors.line, width: 1.5),
                  borderRadius: BorderRadius.circular(IrxRadius.control),
                ),
                child: Center(
                  child: _uploading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add_a_photo_outlined), Text('Add photo', style: TextStyle(fontSize: 12))]),
                ),
              ),
            ),
          ]),
        ],
        const SizedBox(height: IrxSpace.md),
        Row(children: [
          SizedBox(width: 72, height: 72, child: PartIllustration(kind: _illustration)),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _illustration,
              decoration: const InputDecoration(labelText: 'Fallback illustration'),
              items: [for (final e in _illustrations.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) => setState(() => _illustration = v ?? _illustration),
            ),
          ),
        ]),
      ]),
    );

    return PageBody(
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SupplierNav(current: '/supplier/inventory'),
          PageHeader(
            title: _isNew ? 'New listing' : 'Edit listing',
            subtitle: _isNew ? 'Saved as unpublished unless you choose Published.' : _part!.reference,
            actions: [
              if (!_isNew && _part!.status == ListingStatus.published)
                OutlinedButton(onPressed: () => context.go('/parts/${_part!.id}'), child: const Text('View in marketplace')),
              OutlinedButton(onPressed: () => context.go('/supplier/inventory'), child: const Text('Cancel')),
              FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : (_isNew ? 'Create listing' : 'Save changes'))),
            ],
          ),
          if (wide)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 3, child: Column(children: [identity, const SizedBox(height: IrxSpace.lg), specs])),
              const SizedBox(width: IrxSpace.lg),
              Expanded(flex: 2, child: Column(children: [stock, const SizedBox(height: IrxSpace.lg), location, const SizedBox(height: IrxSpace.lg), media])),
            ])
          else
            Column(children: [
              identity,
              const SizedBox(height: IrxSpace.lg),
              stock,
              const SizedBox(height: IrxSpace.lg),
              specs,
              const SizedBox(height: IrxSpace.lg),
              location,
              const SizedBox(height: IrxSpace.lg),
              media,
            ]),
          const SizedBox(height: IrxSpace.lg),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : (_isNew ? 'Create listing' : 'Save changes'))),
          ),
        ]),
      ),
    );
  }
}
