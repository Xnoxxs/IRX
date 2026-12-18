import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/irx_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/request_rules.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/part_illustration.dart';
import '../../data/models/models.dart';

/// Availability request: quantity, preferred pickup date, exact reference
/// confirmation and subtotal review. All rules are re-validated server-side.
class RequestFormPage extends StatefulWidget {
  const RequestFormPage({super.key, required this.partId});
  final String partId;

  @override
  State<RequestFormPage> createState() => _RequestFormPageState();
}

class _RequestFormPageState extends State<RequestFormPage> {
  AsyncData<Part?> _part = const AsyncData.loading();
  final _form = GlobalKey<FormState>();
  final _qty = TextEditingController(text: '1');
  final _ref = TextEditingController();
  final _note = TextEditingController();
  DateTime? _date;
  bool _submitting = false;
  String? _serverError;
  bool _triedSubmit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_part.isLoading) _load();
  }

  Future<void> _load() async {
    try {
      final p = await context.services.catalog.byId(widget.partId);
      if (mounted) setState(() => _part = AsyncData.data(p));
    } catch (e) {
      if (mounted) setState(() => _part = AsyncData.failure(describeError(e)));
    }
  }

  DateTime get _today => DateTime.now();

  Future<void> _pickDate() async {
    final (first, last) = pickupWindow(_today);
    final d = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: _date ?? first,
      helpText: 'Preferred pickup date',
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _submit(Part part) async {
    setState(() => _triedSubmit = true);
    if (!_form.currentState!.validate() || validatePickupDate(_date, _today) != null) return;
    setState(() {
      _submitting = true;
      _serverError = null;
    });
    try {
      final req = await context.services.requests.create(
        partId: part.id,
        quantity: int.parse(_qty.text.trim()),
        pickupDate: _date!,
        referenceConfirmation: _ref.text,
        note: _note.text,
      );
      if (!mounted) return;
      showSnack(context, 'Request ${req.displayNumber} sent to the supplier.');
      context.go('/account/requests?new=${req.id}');
    } catch (e) {
      setState(() => _serverError = describeError(e));
      // Stock may have changed: reload the listing so the form shows current values.
      _load();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_part.isLoading) return const PageBody(child: LoadingView());
    if (_part.error != null) return PageBody(child: ErrorView(message: _part.error!, onRetry: _load));
    final p = _part.value;
    if (p == null || p.status != ListingStatus.published) {
      return PageBody(
        child: MessageView(
          icon: Icons.inventory_2_outlined,
          title: 'This listing cannot be requested',
          message: 'It may have been unpublished or removed.',
          action: FilledButton(onPressed: () => context.go('/catalogue'), child: const Text('Back to catalogue')),
        ),
      );
    }
    if (context.services.session.supplier?.id == p.supplierId) {
      return PageBody(
        child: MessageView(
          icon: Icons.block,
          title: 'This is your own listing',
          message: 'Suppliers cannot request their own stock.',
          action: FilledButton(onPressed: () => context.go('/parts/${p.id}'), child: const Text('Back to listing')),
        ),
      );
    }
    final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;
    final form = _buildForm(context, p);
    final summary = _Summary(part: p, qtyText: _qty.text);
    return PageBody(
      maxWidth: 1080,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go('/parts/${p.id}'),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back to listing'),
          ),
        ),
        const PageHeader(
          eyebrow: 'Availability request',
          title: 'Ask the supplier to confirm stock',
          subtitle: 'This is not an order. The supplier confirms or declines; units are reserved only on acceptance.',
        ),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: form),
            const SizedBox(width: IrxSpace.lg),
            SizedBox(width: 360, child: summary),
          ])
        else
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [summary, const SizedBox(height: IrxSpace.lg), form]),
      ]),
    );
  }

  Widget _buildForm(BuildContext context, Part p) {
    final t = Theme.of(context).textTheme;
    final dateError = _triedSubmit ? validatePickupDate(_date, _today) : null;
    final refOk = referencesMatch(_ref.text, p.reference);
    final (first, last) = pickupWindow(_today);
    return SurfaceCard(
      child: Form(
        key: _form,
        autovalidateMode: _triedSubmit ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('1 · Quantity', style: t.titleMedium),
          const SizedBox(height: 8),
          TextFormField(
            controller: _qty,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Units needed',
              helperText: '${pluralUnits(p.quantityAvailable)} currently available',
              suffixText: 'units',
            ),
            validator: (v) => validateQuantity(v ?? '', p.quantityAvailable),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: IrxSpace.lg),
          Text('2 · Preferred pickup date', style: t.titleMedium),
          const SizedBox(height: 8),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(IrxRadius.control),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Pickup date',
                errorText: dateError,
                helperText: 'Between ${formatDate(first)} and ${formatDate(last)}. A preference — the supplier confirms.',
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
              ),
              child: Text(_date == null ? 'Choose a date' : formatDateLong(_date!),
                  style: TextStyle(color: _date == null ? IrxColors.slate : IrxColors.ink)),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 1; i <= 5; i++)
              ChoiceChip(
                label: Text(i == 1 ? 'Tomorrow' : formatDateLong(first.add(Duration(days: i - 1))).split(' 20').first),
                selected: _date != null && DateUtils.isSameDay(_date, first.add(Duration(days: i - 1))),
                onSelected: (_) => setState(() => _date = first.add(Duration(days: i - 1))),
              ),
          ]),
          const SizedBox(height: IrxSpace.lg),
          Text('3 · Double-check the reference (optional)', style: t.titleMedium),
          const SizedBox(height: 4),
          Text('You are requesting ${p.reference}. If you want, type the reference from the broken part or your repair request to make sure it is the same; spaces and dashes are ignored, suffixes are not. Leave it empty to skip.',
              style: t.bodySmall),
          const SizedBox(height: 8),
          TextFormField(
            controller: _ref,
            style: irxMono(size: 15),
            decoration: InputDecoration(
              labelText: 'Reference to compare (optional)',
              suffixIcon: _ref.text.isEmpty
                  ? null
                  : Icon(refOk ? Icons.check_circle : Icons.cancel, color: refOk ? IrxColors.green : IrxColors.danger),
            ),
            validator: (v) {
              if ((v ?? '').trim().isEmpty) return null;
              if (!referencesMatch(v!, p.reference)) {
                return 'Does not match ${p.reference}. Do not request a different reference as a substitute.';
              }
              return null;
            },
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: IrxSpace.lg),
          Text('4 · Note for the supplier (optional)', style: t.titleMedium),
          const SizedBox(height: 8),
          TextFormField(
            controller: _note,
            maxLines: 3,
            maxLength: 1000,
            decoration: const InputDecoration(hintText: 'e.g. machine stopped, can collect before 10:00, need certificate of origin'),
          ),
          const SizedBox(height: IrxSpace.md),
          // Server errors sit right above the button so they are visible where the user clicked.
          if (_serverError != null) ...[
            Notice(text: _serverError!, tone: NoticeTone.error, icon: Icons.error_outline),
            const SizedBox(height: IrxSpace.md),
          ],
          FilledButton(
            onPressed: _submitting ? null : () => _submit(p),
            child: _submitting
                ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: IrxColors.onGreen))
                : const Text('Send availability request'),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: () => context.go('/parts/${p.id}'), child: const Text('Cancel')),
        ]),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.part, required this.qtyText});
  final Part part;
  final String qtyText;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final q = int.tryParse(qtyText.trim());
    final valid = q != null && q >= 1 && q <= part.quantityAvailable;
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          SizedBox(width: 72, height: 72, child: PartIllustration(kind: part.illustration, imageUrl: part.primaryImageUrl)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ReferenceText(part.reference),
              Text(part.name, style: t.titleMedium),
              Text(part.brand, style: t.bodySmall),
            ]),
          ),
        ]),
        const SizedBox(height: IrxSpace.md),
        const Divider(),
        KeyValueRow('Supplier', part.supplier?.businessName ?? '—'),
        KeyValueRow('Pickup', '${part.pickupCity} · ${formatDistance(part.distanceKm)}'),
        KeyValueRow('Condition', part.condition.label),
        KeyValueRow('Unit price', '${formatEuro(part.unitPrice)} excl. VAT'),
        KeyValueRow('Quantity', valid ? pluralUnits(q) : '—'),
        const Divider(),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text('Estimated subtotal', style: t.titleMedium)),
          Text(valid ? formatEuro(subtotal(part.unitPrice, q)) : '—', style: t.headlineSmall),
        ]),
        Text('Before VAT. Excludes transport and any fees. Price is fixed at the moment you send the request.', style: t.bodySmall),
      ]),
    );
  }
}
