import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../theme/irx_theme.dart';
import '../theme/tokens.dart';

class IrxLogo extends StatelessWidget {
  const IrxLogo({super.key, this.color = Colors.white});
  final Color color;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.swap_horiz_rounded, color: IrxColors.mint, size: 30),
        const SizedBox(width: 6),
        Text('IRX', style: TextStyle(color: color, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -1)),
      ]);
}

class _NavItem {
  const _NavItem(this.label, this.path, this.icon, {this.match});
  final String label;
  final String path;
  final IconData icon;
  final bool Function(String)? match;
  bool active(String loc) => match?.call(loc) ?? loc == path;
}

/// Persistent masthead, navigation and footer around all marketplace pages.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final session = context.services.session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final items = [
          const _NavItem('Marketplace', '/', Icons.storefront_outlined),
          _NavItem('Catalogue', '/catalogue', Icons.grid_view_outlined,
              match: (l) => l.startsWith('/catalogue') || l.startsWith('/parts')),
          if (session.isSignedIn) const _NavItem('My requests', '/account/requests', Icons.receipt_long_outlined),
          if (session.isSupplier)
            _NavItem('Supplier dashboard', '/supplier', Icons.dashboard_outlined, match: (l) => l.startsWith('/supplier')),
        ];
        final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;
        return Scaffold(
          drawer: wide ? null : _MobileDrawer(items: items, location: location),
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Masthead(items: items, location: location, wide: wide)),
              SliverToBoxAdapter(child: child),
              const SliverFillRemaining(hasScrollBody: false, fillOverscroll: false, child: _Footer()),
            ],
          ),
        );
      },
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.items, required this.location, required this.wide});
  final List<_NavItem> items;
  final String location;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final session = context.services.session;
    final w = MediaQuery.sizeOf(context).width;
    final h = w < IrxBreakpoints.mobile ? IrxSpace.md : (w < IrxBreakpoints.tablet ? IrxSpace.lg : IrxSpace.gutter);
    return Material(
      color: IrxColors.brandInk,
      child: Align(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: IrxSpace.maxWidth + h * 2),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: h),
            child: SizedBox(
              height: 72,
              child: Row(children: [
                if (!wide)
                  Builder(
                    builder: (c) => IconButton(
                      tooltip: 'Menu',
                      onPressed: () => Scaffold.of(c).openDrawer(),
                      icon: const Icon(Icons.menu, color: Colors.white),
                    ),
                  ),
                InkWell(
                  onTap: () => context.go('/'),
                  child: const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: IrxLogo()),
                ),
                if (wide) ...[
                  const SizedBox(width: IrxSpace.xxl),
                  for (final item in items) _TopLink(item: item, active: item.active(location)),
                ],
                const Spacer(),
                if (wide) ...[
                  const Icon(Icons.place_outlined, color: Colors.white70, size: 18),
                  const SizedBox(width: 6),
                  const Text('Catalonia, ES', style: TextStyle(color: Colors.white, fontSize: 14)),
                  const SizedBox(width: IrxSpace.lg),
                ],
                const _ThemeToggle(),
                const SizedBox(width: IrxSpace.xxs),
                if (session.isSignedIn)
                  _AccountMenu()
                else ...[
                  TextButton(
                    onPressed: () => context.go('/login'),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: const Text('Sign in'),
                  ),
                  if (w >= IrxBreakpoints.mobile) ...[
                    const SizedBox(width: IrxSpace.xs),
                    FilledButton(
                      onPressed: () => context.go('/register'),
                      style: FilledButton.styleFrom(
                        backgroundColor: IrxColors.mint,
                        foregroundColor: IrxColors.onMint,
                        minimumSize: const Size(0, 40),
                      ),
                      child: const Text('Create account'),
                    ),
                  ],
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    final theme = context.services.theme;
    final (icon, label) = switch (theme.mode) {
      ThemeMode.system => (Icons.brightness_auto_outlined, 'Appearance: system'),
      ThemeMode.light => (Icons.light_mode_outlined, 'Appearance: light'),
      ThemeMode.dark => (Icons.dark_mode_outlined, 'Appearance: dark'),
    };
    return IconButton(
      tooltip: '$label (click to change)',
      onPressed: theme.cycle,
      icon: Icon(icon, color: Colors.white70, size: 20),
    );
  }
}

class _TopLink extends StatelessWidget {
  const _TopLink({required this.item, required this.active});
  final _NavItem item;
  final bool active;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => context.go(item.path),
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: active ? IrxColors.mint : Colors.transparent, width: 3)),
          ),
          alignment: Alignment.center,
          child: Text(
            item.label,
            style: TextStyle(
              color: active ? IrxColors.mint : Colors.white.withValues(alpha: 0.86),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
}

class _AccountMenu extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final session = context.services.session;
    final p = session.profile;
    return PopupMenuButton<String>(
      tooltip: 'Account',
      offset: const Offset(0, 52),
      onSelected: (v) async {
        if (v == 'logout') {
          await session.signOut();
          if (context.mounted) context.go('/');
        } else {
          context.go(v);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p?.fullName ?? session.user?.email ?? '', style: TextStyle(fontWeight: FontWeight.w700, color: IrxColors.ink)),
            Text(p?.companyName ?? session.user?.email ?? '', style: TextStyle(fontSize: 12, color: IrxColors.slate)),
          ]),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: '/account', child: Text('Account & profile')),
        const PopupMenuItem(value: '/account/requests', child: Text('My requests')),
        if (session.isSupplier) const PopupMenuItem(value: '/supplier', child: Text('Supplier dashboard')),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'logout', child: Text('Sign out')),
      ],
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: IrxColors.mint,
          child: Text(p?.initials ?? '?', style: TextStyle(color: IrxColors.ink, fontSize: 13, fontWeight: FontWeight.w700)),
        ),
        if (MediaQuery.sizeOf(context).width >= IrxBreakpoints.mobile) ...[
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(p?.firstName.isNotEmpty == true ? p!.firstName : 'Account',
                overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
          if (session.isSupplier) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: IrxColors.brandInkSoft, borderRadius: BorderRadius.circular(4)),
              child: Text('SUPPLIER', style: irxMono(size: 11, color: IrxColors.mint)),
            ),
          ],
          const Icon(Icons.expand_more, color: Colors.white70),
        ],
      ]),
    );
  }
}

class _MobileDrawer extends StatelessWidget {
  const _MobileDrawer({required this.items, required this.location});
  final List<_NavItem> items;
  final String location;

  @override
  Widget build(BuildContext context) {
    final session = context.services.session;
    return Drawer(
      backgroundColor: IrxColors.brandInk,
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.all(IrxSpace.md), children: [
          const Padding(padding: EdgeInsets.only(bottom: IrxSpace.lg), child: IrxLogo()),
          for (final i in items)
            ListTile(
              leading: Icon(i.icon, color: i.active(location) ? IrxColors.mint : Colors.white70),
              title: Text(i.label, style: TextStyle(color: i.active(location) ? IrxColors.mint : Colors.white)),
              onTap: () {
                Navigator.pop(context);
                context.go(i.path);
              },
            ),
          const Divider(color: Colors.white24),
          if (session.isSignedIn)
            ListTile(
              leading: const Icon(Icons.person_outline, color: Colors.white70),
              title: const Text('Account', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                context.go('/account');
              },
            )
          else
            ListTile(
              leading: const Icon(Icons.person_add_alt, color: Colors.white70),
              title: const Text('Create account', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                context.go('/register');
              },
            ),
        ]),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(border: Border(top: BorderSide(color: IrxColors.line)), color: IrxColors.surface),
          padding: const EdgeInsets.symmetric(horizontal: IrxSpace.lg, vertical: IrxSpace.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: IrxSpace.maxWidth),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 8,
                spacing: 24,
                children: [
                  const Text('IRX · Industrial Resource Exchange — Catalonia pilot',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(
                    'University demonstration. All suppliers, stock and prices are fictional. Brand names describe parts only; no manufacturer verified these listings. Prices exclude VAT.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
