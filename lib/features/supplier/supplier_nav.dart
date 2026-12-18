import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/tokens.dart';

/// Secondary navigation shared by supplier dashboard pages.
class SupplierNav extends StatelessWidget {
  const SupplierNav({super.key, required this.current, this.pendingCount});
  final String current;
  final int? pendingCount;

  @override
  Widget build(BuildContext context) {
    final supplier = context.services.session.supplier;
    Widget tab(String label, String path, IconData icon, {int? badge}) {
      final active = current == path;
      return InkWell(
        onTap: () => context.go(path),
        borderRadius: BorderRadius.circular(IrxRadius.control),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active ? IrxColors.brandInk : Colors.transparent,
            borderRadius: BorderRadius.circular(IrxRadius.control),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: active ? IrxColors.mint : IrxColors.slate),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: active ? Colors.white : IrxColors.ink)),
            if (badge != null && badge > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(color: IrxColors.amber, borderRadius: BorderRadius.circular(999)),
                child: Text('$badge', style: TextStyle(color: IrxColors.dark ? IrxColors.onMint : Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ]),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: IrxSpace.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('SUPPLIER · ${supplier?.businessName.toUpperCase() ?? ''}',
            style: TextStyle(fontSize: 12, letterSpacing: 0.6, color: IrxColors.green, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          tab('Overview', '/supplier', Icons.dashboard_outlined),
          tab('Inventory', '/supplier/inventory', Icons.inventory_2_outlined),
          tab('Incoming requests', '/supplier/requests', Icons.move_to_inbox_outlined, badge: pendingCount),
        ]),
      ]),
    );
  }
}
