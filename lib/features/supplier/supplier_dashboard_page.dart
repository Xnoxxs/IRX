import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/irx_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import 'supplier_nav.dart';

class SupplierDashboardPage extends StatefulWidget {
  const SupplierDashboardPage({super.key});

  @override
  State<SupplierDashboardPage> createState() => _SupplierDashboardPageState();
}

class _SupplierDashboardPageState extends State<SupplierDashboardPage> {
  AsyncData<(SupplierStats, List<AvailabilityRequest>, List<Part>)> _data = const AsyncData.loading();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data.isLoading) _load();
  }

  Future<void> _load() async {
    final s = context.services;
    final supplierId = s.session.supplier!.id;
    setState(() => _data = const AsyncData.loading());
    try {
      final r = await Future.wait([
        s.supplier.stats(),
        s.requests.incoming(supplierId),
        s.supplier.inventory(supplierId),
      ]);
      if (mounted) {
        setState(() => _data = AsyncData.data((r[0] as SupplierStats, r[1] as List<AvailabilityRequest>, r[2] as List<Part>)));
      }
    } catch (e) {
      if (mounted) setState(() => _data = AsyncData.failure(describeError(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _data.value;
    return PageBody(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SupplierNav(current: '/supplier', pendingCount: v?.$1.pendingRequests),
        PageHeader(
          title: 'Overview',
          subtitle: 'Live figures from your listings and requests.',
          actions: [
            OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh')),
            FilledButton.icon(
              onPressed: () => context.go('/supplier/inventory/new'),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New listing'),
            ),
          ],
        ),
        if (_data.isLoading)
          const LoadingView()
        else if (_data.error != null)
          ErrorView(message: _data.error!, onRetry: _load)
        else
          _Body(stats: v!.$1, requests: v.$2, parts: v.$3),
      ]),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.stats, required this.requests, required this.parts});
  final SupplierStats stats;
  final List<AvailabilityRequest> requests;
  final List<Part> parts;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pending = requests.where((r) => r.status == RequestStatus.pending).take(5).toList();
    final lowStock = parts
        .where((p) => p.status == ListingStatus.published && p.quantityAvailable <= 2)
        .toList()
      ..sort((a, b) => a.quantityAvailable.compareTo(b.quantityAvailable));
    final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;

    final metrics = LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 1000 ? 4 : (c.maxWidth > 560 ? 2 : 1);
      final w = (c.maxWidth - 16 * (cols - 1)) / cols;
      Widget m(String label, String value, String hint, IconData icon, {Color? color, VoidCallback? onTap}) =>
          SizedBox(width: w, child: _Metric(label: label, value: value, hint: hint, icon: icon, color: color ?? IrxColors.ink, onTap: onTap));
      return Wrap(spacing: 16, runSpacing: 16, children: [
        m('Total listings', '${stats.totalListings}', '${stats.archived} archived (not counted)', Icons.inventory_2_outlined,
            onTap: () => context.go('/supplier/inventory')),
        m('Published', '${stats.published}', 'Visible in the marketplace', Icons.public, color: IrxColors.green),
        m('Unpublished', '${stats.unpublished}', 'Drafts hidden from buyers', Icons.visibility_off_outlined, color: IrxColors.amber),
        m('Out of stock', '${stats.outOfStock}', 'No unreserved units', Icons.remove_shopping_cart_outlined, color: IrxColors.danger),
        m('Pending requests', '${stats.pendingRequests}', 'Awaiting your answer', Icons.move_to_inbox_outlined,
            color: IrxColors.amber, onTap: () => context.go('/supplier/requests')),
        m('Approved · in progress', '${stats.acceptedRequests + stats.confirmedRequests}', '${stats.acceptedRequests} awaiting payment · ${stats.confirmedRequests} paid, to hand over', Icons.inventory_outlined, color: IrxColors.blue),
        m('Confirmed exchanges', '${stats.completedExchanges}', '${stats.completedThisMonth} this month (North Star)', Icons.handshake_outlined,
            color: IrxColors.green),
        m('Available stock value', formatEuro(stats.inventoryValue), 'Published, unreserved, excl. VAT', Icons.euro),
      ]);
    });

    final pendingCard = SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('Requests awaiting your answer', style: t.titleLarge)),
          TextButton(onPressed: () => context.go('/supplier/requests'), child: const Text('All requests →')),
        ]),
        const SizedBox(height: 8),
        if (pending.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Text('No pending requests. You are up to date.'))
        else
          for (final r in pending) ...[
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${r.quantity} × ${r.reference}', style: irxMono(size: 14)),
              subtitle: Text('${r.buyer?.fullName ?? 'Buyer'} · ${r.buyer?.companyName ?? ''} · pickup ${formatDate(r.pickupDate)}'),
              trailing: Text(formatEuro(r.subtotal), style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => context.go('/supplier/requests'),
            ),
          ],
      ]),
    );

    final stockCard = SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Low or no stock (published)', style: t.titleLarge),
        const SizedBox(height: 8),
        if (lowStock.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Text('All published listings have at least 3 units.'))
        else
          for (final p in lowStock.take(6)) ...[
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(p.reference, style: irxMono(size: 12, color: IrxColors.slate)),
              trailing: Text(
                p.quantityAvailable <= 0 ? 'Out of stock' : pluralUnits(p.quantityAvailable),
                style: TextStyle(color: p.quantityAvailable <= 0 ? IrxColors.danger : IrxColors.amber, fontWeight: FontWeight.w700),
              ),
              onTap: () => context.go('/supplier/inventory/${p.id}'),
            ),
          ],
      ]),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      metrics,
      const SizedBox(height: IrxSpace.lg),
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: pendingCard),
          const SizedBox(width: IrxSpace.lg),
          Expanded(flex: 2, child: stockCard),
        ])
      else ...[pendingCard, const SizedBox(height: IrxSpace.lg), stockCard],
    ]);
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.hint, required this.icon, required this.color, this.onTap});
  final String label;
  final String value;
  final String hint;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: IrxColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IrxRadius.surface),
          side: BorderSide(color: IrxColors.line),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(IrxRadius.surface),
          child: Padding(
            padding: const EdgeInsets.all(IrxSpace.md),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                  Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.15)),
                  Text(hint, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: IrxColors.slate)),
                ]),
              ),
            ]),
          ),
        ),
      );
}
