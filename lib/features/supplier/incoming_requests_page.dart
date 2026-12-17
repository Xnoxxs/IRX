import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../requests/request_card.dart';
import 'supplier_nav.dart';

class IncomingRequestsPage extends StatefulWidget {
  const IncomingRequestsPage({super.key});

  @override
  State<IncomingRequestsPage> createState() => _IncomingRequestsPageState();
}

class _IncomingRequestsPageState extends State<IncomingRequestsPage> {
  AsyncData<List<AvailabilityRequest>> _data = const AsyncData.loading();
  RequestStatus? _filter = RequestStatus.pending;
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
      final list = await s.requests.incoming(s.session.supplier!.id);
      if (mounted) setState(() => _data = AsyncData.data(list));
    } catch (e) {
      if (mounted) setState(() => _data = AsyncData.failure(describeError(e)));
    }
  }

  Future<void> _run(AvailabilityRequest r, Future<void> Function() op, String ok) async {
    setState(() => _busyId = r.id);
    try {
      await op();
      if (mounted) showSnack(context, ok);
    } catch (e) {
      if (mounted) showSnack(context, describeError(e), error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
      await _load(quiet: true);
    }
  }

  Future<String?> _noteDialog(String title, String message, String confirm, {bool destructive = false}) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(message),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Message to the buyer (optional)', hintText: 'e.g. ready at dock 2 from 8:00'),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            style: destructive ? FilledButton.styleFrom(backgroundColor: IrxColors.danger) : null,
            onPressed: () => Navigator.pop(c, true),
            child: Text(confirm),
          ),
        ],
      ),
    );
    return ok == true ? note.text.trim() : null;
  }

  List<Widget> _actions(AvailabilityRequest r) {
    final repo = context.services.requests;
    return [
      if (r.status == RequestStatus.pending) ...[
        FilledButton.icon(
          onPressed: () async {
            final note = await _noteDialog(
              'Accept ${r.displayNumber}?',
              'Confirm you physically have ${r.quantity} × ${r.reference} for pickup around ${formatDate(r.pickupDate)}. '
                  'The units will be reserved and removed from what other buyers can request.',
              'Accept & reserve',
            );
            if (note != null) await _run(r, () => repo.respond(r.id, accept: true, note: note), 'Accepted. ${pluralUnits(r.quantity)} reserved.');
          },
          icon: const Icon(Icons.check, size: 18),
          label: const Text('Confirm availability'),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: IrxColors.danger),
          onPressed: () async {
            final note = await _noteDialog('Decline ${r.displayNumber}?', 'The buyer will see the request as declined.', 'Decline', destructive: true);
            if (note != null) await _run(r, () => repo.respond(r.id, accept: false, note: note), 'Request declined.');
          },
          child: const Text('Decline'),
        ),
      ],
      if (r.status == RequestStatus.accepted && r.supplierConfirmedAt == null)
        FilledButton.icon(
          onPressed: () async {
            final ok = await confirmDialog(
              context,
              title: 'Confirm handover?',
              message: 'Confirm only after the buyer has collected ${r.quantity} × ${r.reference}. '
                  'When both parties confirm, the units are deducted from stock and the exchange is completed.',
              confirmLabel: 'Parts handed over',
            );
            if (ok) await _run(r, () => repo.confirmExchange(r.id), 'Handover confirmed.');
          },
          icon: const Icon(Icons.handshake_outlined, size: 18),
          label: const Text('Confirm handover'),
        ),
      if (r.status == RequestStatus.accepted && !r.anyConfirmation)
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: IrxColors.danger),
          onPressed: () async {
            final note = await _noteDialog(
              'Cancel the reservation?',
              'The request becomes declined and the ${pluralUnits(r.quantity)} are released back to available stock.',
              'Release & decline',
              destructive: true,
            );
            if (note != null) await _run(r, () => repo.respond(r.id, accept: false, note: note), 'Reservation released.');
          },
          child: const Text('Cancel reservation'),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final all = _data.value ?? const <AvailabilityRequest>[];
    final shown = _filter == null ? all : all.where((r) => r.status == _filter).toList();
    final pending = all.where((r) => r.status == RequestStatus.pending).length;
    return PageBody(
      maxWidth: 1100,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SupplierNav(current: '/supplier/requests', pendingCount: pending),
        PageHeader(
          title: 'Incoming requests',
          subtitle: 'Confirm stock, reserve units and record handovers. Every action is validated by the database.',
          actions: [OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh'))],
        ),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final s in [RequestStatus.pending, RequestStatus.accepted, RequestStatus.completed, RequestStatus.declined, RequestStatus.withdrawn, null])
            ChoiceChip(
              label: Text('${s?.label ?? 'All'} (${s == null ? all.length : all.where((r) => r.status == s).length})'),
              selected: _filter == s,
              onSelected: (_) => setState(() => _filter = s),
            ),
        ]),
        const SizedBox(height: IrxSpace.lg),
        if (_data.isLoading)
          const LoadingView(label: 'Loading requests…')
        else if (_data.error != null)
          ErrorView(message: _data.error!, onRetry: _load)
        else if (shown.isEmpty)
          const SurfaceCard(child: MessageView(icon: Icons.move_to_inbox_outlined, title: 'No requests in this view'))
        else
          for (final r in shown) ...[
            RequestCard(request: r, viewer: RequestViewer.supplier, busy: _busyId == r.id, actions: _actions(r)),
            const SizedBox(height: IrxSpace.md),
          ],
      ]),
    );
  }
}
