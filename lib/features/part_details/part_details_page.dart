import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/irx_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/part_card.dart';
import '../../core/widgets/part_illustration.dart';
import '../../data/models/models.dart';

class _Details {
  _Details(this.part, this.openRequest, this.sameRef);
  final Part part;
  final AvailabilityRequest? openRequest;
  final List<Part> sameRef;
}

class PartDetailsPage extends StatefulWidget {
  const PartDetailsPage({super.key, required this.partId});
  final String partId;

  @override
  State<PartDetailsPage> createState() => _PartDetailsPageState();
}

class _PartDetailsPageState extends State<PartDetailsPage> {
  AsyncData<_Details?> _data = const AsyncData.loading();
  int _image = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data.isLoading) _load();
  }

  @override
  void didUpdateWidget(PartDetailsPage old) {
    super.didUpdateWidget(old);
    if (old.partId != widget.partId) {
      _image = 0;
      _load();
    }
  }

  Future<void> _load() async {
    final s = context.services;
    setState(() => _data = const AsyncData.loading());
    try {
      final part = await s.catalog.byId(widget.partId);
      if (part == null) {
        if (mounted) setState(() => _data = const AsyncData.data(null));
        return;
      }
      final results = await Future.wait([
        s.session.isSignedIn ? s.requests.openRequestFor(part.id) : Future.value(null),
        s.catalog.sameReference(part),
      ]);
      if (!mounted) return;
      setState(() => _data = AsyncData.data(
          _Details(part, results[0] as AvailabilityRequest?, results[1] as List<Part>)));
    } catch (e) {
      if (mounted) setState(() => _data = AsyncData.failure(describeError(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_data.isLoading) return const PageBody(child: LoadingView(label: 'Loading listing…'));
    if (_data.error != null) return PageBody(child: ErrorView(message: _data.error!, onRetry: _load));
    final d = _data.value;
    if (d == null) {
      return PageBody(
        child: MessageView(
          icon: Icons.inventory_2_outlined,
          title: 'Listing not available',
          message: 'This listing does not exist or is no longer published.',
          action: FilledButton(onPressed: () => context.go('/catalogue'), child: const Text('Back to catalogue')),
        ),
      );
    }
    final p = d.part;
    final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;
    final gallery = _Gallery(part: p, index: _image, onSelect: (i) => setState(() => _image = i));
    final panel = _BuyPanel(details: d);
    final info = _InfoSections(part: p);

    return PageBody(
      padTop: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Breadcrumb(part: p),
        const SizedBox(height: IrxSpace.md),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 7, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [gallery, const SizedBox(height: IrxSpace.lg), info])),
            const SizedBox(width: IrxSpace.lg),
            SizedBox(width: 400, child: panel),
          ])
        else
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            gallery,
            const SizedBox(height: IrxSpace.md),
            panel,
            const SizedBox(height: IrxSpace.lg),
            info,
          ]),
        if (d.sameRef.isNotEmpty) ...[
          const SizedBox(height: IrxSpace.xxl),
          Text('Other listings with the identical reference ${p.reference}', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text('Exact reference matches only. IRX never proposes substitute parts.', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: IrxSpace.md),
          PartGrid(parts: d.sameRef),
        ],
      ]),
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.part});
  final Part part;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
      InkWell(onTap: () => context.go('/catalogue'), child: Text('Catalogue', style: style?.copyWith(color: IrxColors.green))),
      const Icon(Icons.chevron_right, size: 16, color: IrxColors.slate),
      if (part.category != null) ...[
        InkWell(
          onTap: () => context.go('/catalogue?category=${part.category!.slug}'),
          child: Text(part.category!.name, style: style?.copyWith(color: IrxColors.green)),
        ),
        const Icon(Icons.chevron_right, size: 16, color: IrxColors.slate),
      ],
      Text(part.reference, style: irxMono(size: 12, color: IrxColors.slate)),
    ]);
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.part, required this.index, required this.onSelect});
  final Part part;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final imgs = part.images;
    final current = imgs.isEmpty ? null : imgs[index.clamp(0, imgs.length - 1)].url;
    return SurfaceCard(
      padding: const EdgeInsets.all(IrxSpace.sm),
      child: Column(children: [
        AspectRatio(aspectRatio: 16 / 10, child: PartIllustration(kind: part.illustration, imageUrl: current)),
        if (imgs.length > 1) ...[
          const SizedBox(height: IrxSpace.sm),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: imgs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => InkWell(
                onTap: () => onSelect(i),
                child: Container(
                  width: 84,
                  decoration: BoxDecoration(
                    border: Border.all(color: i == index ? IrxColors.green : IrxColors.line, width: 2),
                    borderRadius: BorderRadius.circular(IrxRadius.control),
                  ),
                  child: PartIllustration(kind: part.illustration, imageUrl: imgs[i].url, radius: 6),
                ),
              ),
            ),
          ),
        ],
        if (imgs.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Illustration — no supplier photo uploaded yet', style: Theme.of(context).textTheme.bodySmall),
          ),
      ]),
    );
  }
}

class _InfoSections extends StatelessWidget {
  const _InfoSections({required this.part});
  final Part part;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SurfaceCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Technical specifications', style: t.titleLarge),
          const SizedBox(height: IrxSpace.sm),
          KeyValueRow('Manufacturer reference', part.reference, mono: true),
          const Divider(),
          KeyValueRow('Brand', part.brand),
          const Divider(),
          if (part.category != null) ...[KeyValueRow('Category', part.category!.name), const Divider()],
          for (final e in part.specs.entries) ...[KeyValueRow(e.key, e.value), const Divider()],
          KeyValueRow('Condition', part.condition.label),
          const SizedBox(height: IrxSpace.sm),
          const Notice(
            icon: Icons.rule,
            tone: NoticeTone.warning,
            text: 'Specifications are provided by the supplier. Verify the full reference, including suffixes, against your work order or equipment documentation. IRX does not certify fit or interchangeability.',
          ),
        ]),
      ),
      const SizedBox(height: IrxSpace.lg),
      SurfaceCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Description', style: t.titleLarge),
          const SizedBox(height: IrxSpace.sm),
          Text(part.description.isEmpty ? 'No description provided.' : part.description, style: t.bodyLarge),
          const SizedBox(height: IrxSpace.md),
          Text('Listed ${formatDate(part.createdAt)} · last updated ${formatDateTime(part.updatedAt)}', style: t.bodySmall),
        ]),
      ),
    ]);
  }
}

class _BuyPanel extends StatelessWidget {
  const _BuyPanel({required this.details});
  final _Details details;

  @override
  Widget build(BuildContext context) {
    final p = details.part;
    final t = Theme.of(context).textTheme;
    final session = context.services.session;
    final own = session.supplier?.id == p.supplierId;
    final open = details.openRequest;

    Widget cta;
    if (own) {
      cta = FilledButton.icon(
        onPressed: () => context.go('/supplier/inventory/${p.id}'),
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Manage this listing'),
      );
    } else if (open != null) {
      cta = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Notice(
          tone: NoticeTone.info,
          icon: Icons.receipt_long_outlined,
          text: 'You already have request ${open.displayNumber} for ${pluralUnits(open.quantity)} (${open.status.label}). One open request per listing is allowed.',
        ),
        const SizedBox(height: IrxSpace.sm),
        OutlinedButton(onPressed: () => context.go('/account/requests?new=${open.id}'), child: const Text('View my request')),
      ]);
    } else if (!p.inStock || p.status != ListingStatus.published) {
      cta = const FilledButton(onPressed: null, child: Text('Not available to request'));
    } else if (!session.isSignedIn) {
      cta = FilledButton(
        onPressed: () => context.go('/login?from=${Uri.encodeComponent('/parts/${p.id}/request')}'),
        child: const Text('Sign in to request availability'),
      );
    } else {
      cta = FilledButton.icon(
        onPressed: () => context.go('/parts/${p.id}/request'),
        icon: const Icon(Icons.arrow_forward, size: 18),
        iconAlignment: IconAlignment.end,
        label: const Text('Request availability'),
      );
    }

    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ReferenceText(p.reference, size: 15),
        const SizedBox(height: 6),
        Text(p.name, style: t.headlineSmall),
        Text(p.brand, style: t.bodyMedium?.copyWith(color: IrxColors.slate)),
        const SizedBox(height: IrxSpace.sm),
        Wrap(spacing: 6, runSpacing: 6, children: [
          ConditionPill(p.condition),
          if (p.status != ListingStatus.published) ListingStatusPill(p.status),
        ]),
        const SizedBox(height: IrxSpace.md),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(formatEuro(p.unitPrice), style: t.headlineMedium),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('per unit · excl. VAT', style: t.bodySmall)),
        ]),
        const SizedBox(height: IrxSpace.md),
        const Divider(),
        KeyValueRow('Available to request', p.inStock ? pluralUnits(p.quantityAvailable) : 'Out of stock', emphasize: true),
        if (p.quantityReserved > 0) KeyValueRow('Reserved for accepted requests', pluralUnits(p.quantityReserved)),
        KeyValueRow('Pickup', '${p.pickupCity} · ${formatDistance(p.distanceKm)}'),
        if (p.pickupAddress != null) KeyValueRow('Pickup address', p.pickupAddress!),
        const Divider(),
        const SizedBox(height: IrxSpace.md),
        cta,
        const SizedBox(height: IrxSpace.sm),
        Text(
          'A request asks the supplier to confirm stock. Units are reserved only if the supplier accepts. No payment is taken through IRX.',
          style: t.bodySmall,
          textAlign: TextAlign.center,
        ),
        if (p.supplier != null) ...[
          const SizedBox(height: IrxSpace.lg),
          const MonoLabel('Supplier'),
          const SizedBox(height: 8),
          Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: IrxColors.ink, borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.factory_outlined, color: IrxColors.mint, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.supplier!.businessName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(p.supplier!.city, style: t.bodySmall),
              ]),
            ),
          ]),
          if (p.supplier!.description != null) ...[
            const SizedBox(height: 8),
            Text(p.supplier!.description!, style: t.bodySmall),
          ],
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
            onPressed: () => context.go('/catalogue?q=${Uri.encodeComponent(p.pickupCity)}'),
            child: Text('More stock in ${p.pickupCity} →'),
          ),
        ],
      ]),
    );
  }
}
