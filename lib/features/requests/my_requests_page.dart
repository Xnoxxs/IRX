import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import 'request_card.dart';

enum _Tab { open, closed, all }

class MyRequestsPage extends StatefulWidget {
  const MyRequestsPage({super.key, this.highlightId});
  final String? highlightId;

  @override
  State<MyRequestsPage> createState() => _MyRequestsPageState();
}

class _MyRequestsPageState extends State<MyRequestsPage> {
  AsyncData<List<AvailabilityRequest>> _data = const AsyncData.loading();
  _Tab _tab = _Tab.open;
  String? _busyId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data.isLoading) _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() => _data = const AsyncData.loading());
    try {
      final list = await context.services.requests.mine();
      if (mounted) setState(() => _data = AsyncData.data(list));
    } catch (e) {
      if (mounted) setState(() => _data = AsyncData.failure(describeError(e)));
    }
  }

  Future<void> _run(AvailabilityRequest r, Future<void> Function() op, String success) async {
    setState(() => _busyId = r.id);
    try {
      await op();
      if (mounted) showSnack(context, success);
    } catch (e) {
      if (mounted) showSnack(context, describeError(e), error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
      await _load(quiet: true);
    }
  }

  List<Widget> _actions(AvailabilityRequest r) {
    final repo = context.services.requests;
    return [
      if (r.status == RequestStatus.accepted)
        FilledButton.icon(
          onPressed: () async {
            final ok = await confirmDialog(
              context,
              title: 'Pay ${formatEuro(r.subtotal)} (demo)?',
              message: 'This is a simulated payment for demonstration only: no money is charged and no card is needed. '
                  'After paying, request ${r.displayNumber} is officially confirmed and can no longer be withdrawn.',
              confirmLabel: 'Pay (demo)',
            );
            if (ok) await _run(r, () => repo.payDemo(r.id), 'Payment simulated. Request ${r.displayNumber} is confirmed.');
          },
          icon: const Icon(Icons.payments_outlined, size: 18),
          label: Text('Pay ${formatEuro(r.subtotal)} (demo)'),
        ),
      if (r.status.cancellable)
        OutlinedButton(
          onPressed: () async {
            final ok = await confirmDialog(
              context,
              title: 'Withdraw request ${r.displayNumber}?',
              message: r.status == RequestStatus.accepted
                  ? 'The supplier has reserved these units for you. Withdrawing releases the reservation. This cannot be undone.'
                  : 'The supplier will no longer see this as an open request. This cannot be undone.',
              confirmLabel: 'Withdraw request',
              destructive: true,
            );
            if (ok) await _run(r, () => repo.withdraw(r.id), 'Request withdrawn.');
          },
          style: OutlinedButton.styleFrom(foregroundColor: IrxColors.danger),
          child: const Text('Withdraw'),
        ),
      if (!r.status.isOpen)
        OutlinedButton(onPressed: () => context.go('/parts/${r.partId}'), child: const Text('View listing')),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final all = _data.value ?? const <AvailabilityRequest>[];
    final open = all.where((r) => r.status.isOpen).toList();
    final closed = all.where((r) => !r.status.isOpen).toList();
    final shown = switch (_tab) { _Tab.open => open, _Tab.closed => closed, _Tab.all => all };
    return PageBody(
      maxWidth: 1000,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageHeader(
          eyebrow: 'Account',
          title: 'My availability requests',
          subtitle: 'Track what you asked suppliers to confirm. Pending requests do not reserve stock.',
          actions: [
            OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh')),
            FilledButton(onPressed: () => context.go('/catalogue'), child: const Text('Find parts')),
          ],
        ),
        SegmentedButton<_Tab>(
          segments: [
            ButtonSegment(value: _Tab.open, label: Text('Open (${open.length})')),
            ButtonSegment(value: _Tab.closed, label: Text('Closed (${closed.length})')),
            ButtonSegment(value: _Tab.all, label: Text('All (${all.length})')),
          ],
          selected: {_tab},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _tab = s.first),
        ),
        const SizedBox(height: IrxSpace.lg),
        if (_data.isLoading)
          const LoadingView(label: 'Loading your requests…')
        else if (_data.error != null)
          ErrorView(message: _data.error!, onRetry: _load)
        else if (shown.isEmpty)
          SurfaceCard(
            child: MessageView(
              icon: Icons.receipt_long_outlined,
              title: _tab == _Tab.open ? 'No open requests' : 'Nothing here yet',
              message: 'Find a part by its exact reference and request availability from the supplier.',
              action: FilledButton(onPressed: () => context.go('/catalogue'), child: const Text('Search the catalogue')),
            ),
          )
        else
          for (final r in shown) ...[
            RequestCard(
              request: r,
              viewer: RequestViewer.buyer,
              highlight: r.id == widget.highlightId,
              busy: _busyId == r.id,
              actions: _actions(r),
            ),
            const SizedBox(height: IrxSpace.md),
          ],
      ]),
    );
  }
}
