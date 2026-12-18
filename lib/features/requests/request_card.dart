import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/irx_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/part_illustration.dart';
import '../../data/models/models.dart';

enum RequestViewer { buyer, supplier }

/// One availability request, rendered for either party. Shows the snapshot
/// values agreed at request time, the status history and allowed actions.
class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.request,
    required this.viewer,
    required this.actions,
    this.highlight = false,
    this.busy = false,
  });

  final AvailabilityRequest request;
  final RequestViewer viewer;
  final List<Widget> actions;
  final bool highlight;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final t = Theme.of(context).textTheme;
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final facts = Wrap(spacing: IrxSpace.xl, runSpacing: IrxSpace.sm, children: [
      _Fact('Quantity', pluralUnits(r.quantity)),
      _Fact('Preferred pickup', formatDateLong(r.pickupDate)),
      _Fact('Unit price (agreed)', formatEuro(r.unitPrice)),
      _Fact('Subtotal excl. VAT', formatEuro(r.subtotal), strong: true),
      _Fact('Pickup at', r.pickupCity),
    ]);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: IrxColors.surface,
        borderRadius: BorderRadius.circular(IrxRadius.surface),
        border: Border.all(color: highlight ? IrxColors.green : IrxColors.line, width: highlight ? 2 : 1),
      ),
      padding: const EdgeInsets.all(IrxSpace.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(r.displayNumber, style: irxMono(size: 13, color: IrxColors.slate)),
            RequestStatusPill(r.status),
            Text('Sent ${formatDateTime(r.createdAt)}', style: t.bodySmall),
          ],
        ),
        const SizedBox(height: IrxSpace.md),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 64, height: 64, child: PartIllustration(kind: r.partIllustration)),
          const SizedBox(width: IrxSpace.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ReferenceText(r.reference),
              Text('${r.partName} · ${r.brand}', style: t.titleMedium),
              Text(
                viewer == RequestViewer.buyer ? 'Supplier: ${r.supplierName ?? '—'}' : 'Condition at request: ${r.condition.label}',
                style: t.bodySmall,
              ),
            ]),
          ),
          if (wide && viewer == RequestViewer.buyer)
            TextButton(onPressed: () => context.go('/parts/${r.partId}'), child: const Text('View listing')),
        ]),
        const SizedBox(height: IrxSpace.md),
        facts,
        if (viewer == RequestViewer.supplier && r.buyer != null) ...[
          const SizedBox(height: IrxSpace.md),
          _BuyerBox(buyer: r.buyer!),
        ],
        if (r.buyerNote != null) ...[
          const SizedBox(height: IrxSpace.md),
          _Quote(label: 'Buyer note', text: r.buyerNote!),
        ],
        if (r.supplierNote != null) ...[
          const SizedBox(height: IrxSpace.sm),
          _Quote(label: 'Supplier note', text: r.supplierNote!),
        ],
        if (r.status == RequestStatus.accepted || r.status == RequestStatus.confirmed) ...[
          const SizedBox(height: IrxSpace.md),
          _HandoverStatus(request: r, viewer: viewer),
        ],
        const SizedBox(height: IrxSpace.md),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text('Status history (${r.events.length})', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          children: [
            for (final e in r.events)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: EdgeInsets.only(top: 5), child: Icon(Icons.circle, size: 8, color: IrxColors.green)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(e.note == null ? e.label : '${e.label} — “${e.note}”')),
                  Text(formatDateTime(e.createdAt), style: t.bodySmall),
                ]),
              ),
          ],
        ),
        if (actions.isNotEmpty) ...[
          const Divider(),
          const SizedBox(height: IrxSpace.sm),
          busy
              ? const Align(alignment: Alignment.centerLeft, child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)))
              : Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ]),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontWeight: strong ? FontWeight.w700 : FontWeight.w600, fontSize: strong ? 16 : 14)),
      ]);
}

class _Quote extends StatelessWidget {
  const _Quote({required this.label, required this.text});
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(IrxSpace.sm),
        decoration: BoxDecoration(color: IrxColors.paper, borderRadius: BorderRadius.circular(IrxRadius.control)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          MonoLabel(label, size: 11),
          const SizedBox(height: 4),
          Text(text),
        ]),
      );
}

class _BuyerBox extends StatelessWidget {
  const _BuyerBox({required this.buyer});
  final UserProfile buyer;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(IrxSpace.sm),
        decoration: BoxDecoration(border: Border.all(color: IrxColors.line), borderRadius: BorderRadius.circular(IrxRadius.control)),
        child: Wrap(spacing: IrxSpace.xl, runSpacing: 8, children: [
          _Fact('Buyer', buyer.fullName),
          _Fact('Company', [buyer.companyName, buyer.companyCity].whereType<String>().join(' · ').ifEmpty('—')),
          _Fact('Role', buyer.jobTitle ?? '—'),
          _Fact('E-mail', buyer.email),
          _Fact('Phone', buyer.phone ?? '—'),
        ]),
      );
}

class _HandoverStatus extends StatelessWidget {
  const _HandoverStatus({required this.request, required this.viewer});
  final AvailabilityRequest request;
  final RequestViewer viewer;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final buyer = viewer == RequestViewer.buyer;
    final paid = r.paidAt != null;
    Widget step(bool done, String text) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(children: [
            Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, size: 18, color: done ? IrxColors.green : IrxColors.slate),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ]),
        );
    final headline = switch ((paid, buyer)) {
      (false, true) => 'The supplier approved and reserved ${pluralUnits(r.quantity)} for you. Pay to confirm the request.',
      (false, false) => 'You reserved ${pluralUnits(r.quantity)}. Waiting for the buyer to pay.',
      (true, true) => 'Paid and confirmed. Collect the parts; the supplier confirms the handover.',
      (true, false) => 'The buyer has paid. Confirm the handover once the parts are collected.',
    };
    return Container(
      padding: const EdgeInsets.all(IrxSpace.sm),
      decoration: BoxDecoration(color: paid ? IrxColors.greenTint : IrxColors.blueTint, borderRadius: BorderRadius.circular(IrxRadius.control)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(headline, style: TextStyle(color: paid ? IrxColors.green : IrxColors.blue, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        step(true, 'Approved by supplier · units reserved${r.respondedAt == null ? '' : ' · ${formatDateTime(r.respondedAt!)}'}'),
        step(paid, paid ? 'Paid by buyer (demo) · ${formatDateTime(r.paidAt!)}${r.paymentReference == null ? '' : ' · ${r.paymentReference}'}' : 'Payment by buyer'),
        step(false, 'Handover confirmed by supplier'),
        const SizedBox(height: 6),
        Text('Payment is simulated for the demo: no money is charged. Stock is deducted when the supplier confirms the handover.',
            style: TextStyle(fontSize: 12, color: IrxColors.slate)),
      ]),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
