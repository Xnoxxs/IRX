import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../theme/irx_theme.dart';
import '../theme/tokens.dart';

/// Centred, max-width content column used by every page.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.maxWidth = IrxSpace.maxWidth, this.padTop = true});
  final Widget child;
  final double maxWidth;
  final bool padTop;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final h = w < IrxBreakpoints.mobile ? IrxSpace.md : (w < IrxBreakpoints.tablet ? IrxSpace.lg : IrxSpace.gutter);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth + h * 2),
        child: Padding(
          padding: EdgeInsets.fromLTRB(h, padTop ? IrxSpace.xl : 0, h, IrxSpace.xxl),
          child: child,
        ),
      ),
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(IrxSpace.lg)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: IrxColors.surface,
          borderRadius: BorderRadius.circular(IrxRadius.surface),
          border: Border.all(color: IrxColors.line),
        ),
        child: Padding(padding: padding, child: child),
      );
}

class MonoLabel extends StatelessWidget {
  const MonoLabel(this.text, {super.key, this.color, this.size = 12});
  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: irxMono(size: size, color: color ?? IrxColors.slate));
}

class ReferenceText extends StatelessWidget {
  const ReferenceText(this.reference, {super.key, this.size = 13, this.color});
  final String reference;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SelectableText(reference, style: irxMono(size: size, color: color ?? IrxColors.green));
}

class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.emphasize = false, this.mono = false});
  final String label;
  final String value;
  final bool emphasize;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: Text(label, style: t.bodyMedium?.copyWith(color: IrxColors.slate))),
          const SizedBox(width: IrxSpace.sm),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: mono
                  ? irxMono(size: 13)
                  : t.bodyMedium?.copyWith(fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, required this.fg, required this.bg, this.icon});
  final String text;
  final Color fg;
  final Color bg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(text, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      );
}

class RequestStatusPill extends StatelessWidget {
  const RequestStatusPill(this.status, {super.key});
  final RequestStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
        RequestStatus.pending => Pill(status.label, fg: IrxColors.amber, bg: IrxColors.amberTint, icon: Icons.schedule),
        RequestStatus.accepted => Pill(status.label, fg: IrxColors.blue, bg: IrxColors.blueTint, icon: Icons.inventory_2_outlined),
        RequestStatus.confirmed => Pill(status.label, fg: IrxColors.green, bg: IrxColors.greenTint, icon: Icons.verified_outlined),
        RequestStatus.completed => Pill(status.label, fg: IrxColors.green, bg: IrxColors.greenTint, icon: Icons.task_alt),
        RequestStatus.declined => Pill(status.label, fg: IrxColors.danger, bg: IrxColors.dangerTint, icon: Icons.block),
        RequestStatus.withdrawn => Pill(status.label, fg: IrxColors.slate, bg: IrxColors.paper, icon: Icons.undo),
      };
}

class ListingStatusPill extends StatelessWidget {
  const ListingStatusPill(this.status, {super.key});
  final ListingStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
        ListingStatus.published => Pill(status.label, fg: IrxColors.green, bg: IrxColors.greenTint),
        ListingStatus.draft => Pill(status.label, fg: IrxColors.amber, bg: IrxColors.amberTint),
        ListingStatus.archived => Pill(status.label, fg: IrxColors.slate, bg: IrxColors.paper),
      };
}

class ConditionPill extends StatelessWidget {
  const ConditionPill(this.condition, {super.key});
  final PartCondition condition;

  @override
  Widget build(BuildContext context) => Pill(condition.label, fg: IrxColors.ink, bg: IrxColors.paper);
}

/// Standard loading / error / empty presentations.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Loading…'});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 64),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
            const SizedBox(height: IrxSpace.sm),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      );
}

class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.icon, required this.title, this.message, this.action});
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: IrxSpace.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: IrxColors.greenTint, shape: BoxShape.circle),
              child: Icon(icon, color: IrxColors.green),
            ),
            const SizedBox(height: IrxSpace.md),
            Text(title, style: t.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: IrxSpace.xs),
              Text(message!, style: t.bodyMedium?.copyWith(color: IrxColors.slate), textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: IrxSpace.md), action!],
          ]),
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => MessageView(
        icon: Icons.error_outline,
        title: 'Could not load this information',
        message: message,
        action: onRetry == null ? null : OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh, size: 18), label: const Text('Try again')),
      );
}

class Notice extends StatelessWidget {
  const Notice({super.key, required this.text, this.icon = Icons.info_outline, this.tone = NoticeTone.info});
  final String text;
  final IconData icon;
  final NoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      NoticeTone.info => (IrxColors.blue, IrxColors.blueTint),
      NoticeTone.warning => (IrxColors.amber, IrxColors.amberTint),
      NoticeTone.error => (IrxColors.danger, IrxColors.dangerTint),
      NoticeTone.success => (IrxColors.green, IrxColors.greenTint),
    };
    return Container(
      padding: const EdgeInsets.all(IrxSpace.sm),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(IrxRadius.control)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: fg),
        const SizedBox(width: IrxSpace.xs),
        Expanded(child: Text(text, style: TextStyle(color: fg, fontSize: 13, height: 1.4, fontWeight: FontWeight.w500))),
      ]),
    );
  }
}

enum NoticeTone { info, warning, error, success }

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.eyebrow, this.actions = const []});
  final String title;
  final String? subtitle;
  final String? eyebrow;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final narrow = MediaQuery.sizeOf(context).width < IrxBreakpoints.mobile;
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (eyebrow != null) ...[MonoLabel(eyebrow!, color: IrxColors.green), const SizedBox(height: 6)],
      Text(title, style: narrow ? t.headlineSmall : t.headlineMedium),
      if (subtitle != null) ...[
        const SizedBox(height: 6),
        Text(subtitle!, style: t.bodyMedium?.copyWith(color: IrxColors.slate)),
      ],
    ]);
    return Padding(
      padding: const EdgeInsets.only(bottom: IrxSpace.lg),
      child: narrow || actions.isEmpty
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              text,
              if (actions.isNotEmpty) ...[const SizedBox(height: IrxSpace.md), Wrap(spacing: 8, runSpacing: 8, children: actions)],
            ])
          : Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: text),
              Wrap(spacing: 8, children: actions),
            ]),
    );
  }
}

/// Lightweight async state holder used by page controllers.
class AsyncData<T> {
  const AsyncData.loading() : value = null, error = null, isLoading = true;
  const AsyncData.data(T this.value) : error = null, isLoading = false;
  const AsyncData.failure(String this.error) : value = null, isLoading = false;
  final T? value;
  final String? error;
  final bool isLoading;
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Text(message)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: IrxColors.danger) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? IrxColors.danger : IrxColors.brandInk,
    ));
}
