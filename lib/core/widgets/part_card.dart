import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../theme/irx_theme.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';
import 'part_illustration.dart';

/// Marketplace product card: technical identity and stock first, price second.
class PartCard extends StatelessWidget {
  const PartCard({super.key, required this.part});
  final Part part;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final available = part.quantityAvailable;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IrxRadius.surface),
        side: const BorderSide(color: IrxColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/parts/${part.id}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(children: [
              Positioned.fill(
                child: PartIllustration(kind: part.illustration, imageUrl: part.primaryImageUrl, radius: 0),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
                  child: Text(part.condition.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(part.reference, maxLines: 1, overflow: TextOverflow.ellipsis, style: irxMono(size: 13, color: IrxColors.green)),
              const SizedBox(height: 4),
              Text(part.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleMedium),
              Text(part.brand, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.place_outlined, size: 15, color: IrxColors.slate),
                const SizedBox(width: 3),
                Expanded(
                  child: Text('${part.pickupCity} · ${formatDistance(part.distanceKm)}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                ),
              ]),
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(formatEuro(part.unitPrice), style: t.titleLarge),
                    Text('per unit, excl. VAT', style: t.bodySmall?.copyWith(fontSize: 11)),
                  ]),
                ),
                Text(
                  available > 0 ? '${pluralUnits(available)} available' : 'Out of stock',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: available > 0 ? IrxColors.green : IrxColors.danger,
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Responsive grid of part cards.
class PartGrid extends StatelessWidget {
  const PartGrid({super.key, required this.parts, this.maxColumns = 4});
  final List<Part> parts;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = (c.maxWidth / 270).floor().clamp(1, maxColumns);
      const gap = IrxSpace.md;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final p in parts) SizedBox(width: w, child: PartCard(part: p))],
      );
    });
  }
}
