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
import '../../data/models/catalog_query.dart';
import '../../data/models/models.dart';

class _HomeData {
  _HomeData(this.categories, this.counts, this.recent, this.locations, this.nearby);
  final List<Category> categories;
  final Map<int, int> counts;
  final List<Part> recent;
  final List<({String city, double km, int count})> locations;
  final List<Part> nearby;
  int get totalListings => counts.values.fold(0, (a, b) => a + b);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  AsyncData<_HomeData> _data = const AsyncData.loading();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data.isLoading) _load();
  }

  Future<void> _load() async {
    final repo = context.services.catalog;
    setState(() => _data = const AsyncData.loading());
    try {
      final r = await Future.wait([
        repo.categories(),
        repo.publishedCountsByCategory(),
        repo.recent(limit: 8),
        repo.pickupLocations(),
        repo.nearby(maxKm: 15, limit: 4),
      ]);
      if (!mounted) return;
      setState(() => _data = AsyncData.data(_HomeData(
            r[0] as List<Category>,
            r[1] as Map<int, int>,
            r[2] as List<Part>,
            r[3] as List<({String city, double km, int count})>,
            r[4] as List<Part>,
          )));
    } catch (e) {
      if (mounted) setState(() => _data = AsyncData.failure(describeError(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Hero(totalListings: d?.totalListings, locations: d?.locations.length),
      PageBody(
        child: _data.isLoading
            ? const LoadingView(label: 'Loading marketplace…')
            : _data.error != null
                ? ErrorView(message: _data.error!, onRetry: _load)
                : _Sections(data: d!),
      ),
    ]);
  }
}

class _Hero extends StatefulWidget {
  const _Hero({this.totalListings, this.locations});
  final int? totalListings;
  final int? locations;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  final _q = TextEditingController();

  void _search([String? value]) {
    final q = (value ?? _q.text).trim();
    context.go(Uri(path: '/catalogue', queryParameters: CatalogQuery(search: q).toQueryParameters()).toString());
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final narrow = w < IrxBreakpoints.tablet;
    final t = Theme.of(context).textTheme;
    final h = w < IrxBreakpoints.mobile ? IrxSpace.md : (w < IrxBreakpoints.tablet ? IrxSpace.lg : IrxSpace.gutter);
    return Container(
      color: IrxColors.brandInk,
      child: Align(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: IrxSpace.maxWidth + h * 2),
          child: Padding(
            padding: EdgeInsets.fromLTRB(h, narrow ? 32 : 56, h, narrow ? 32 : 64),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(
                flex: 7,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  MonoLabel('Surplus industrial spare parts · Catalonia', color: IrxColors.mint),
                  const SizedBox(height: IrxSpace.md),
                  Text(
                    'Find the exact part in stock nearby — before you order new.',
                    style: (narrow ? t.headlineMedium : t.displaySmall)?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: IrxSpace.md),
                  Text(
                    'Search by manufacturer reference, compare condition, stock and pickup distance, and ask the supplier to confirm availability.',
                    style: t.bodyLarge?.copyWith(color: Colors.white70),
                  ),
                  const SizedBox(height: IrxSpace.lg),
                  _SearchBox(controller: _q, onSubmit: _search),
                  const SizedBox(height: IrxSpace.sm),
                  Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    const Text('Try:', style: TextStyle(color: Colors.white60, fontSize: 13)),
                    for (final ex in const ['6205-2RS', 'HTD 5M-450', 'LC1D18BD', 'Festo', 'DN25'])
                      ActionChip(
                        label: Text(ex, style: irxMono(size: 12, color: Colors.white)),
                        backgroundColor: IrxColors.brandInkSoft,
                        side: BorderSide(color: IrxColors.brandInkSoft),
                        onPressed: () => _search(ex),
                      ),
                  ]),
                  if (widget.totalListings != null) ...[
                    const SizedBox(height: IrxSpace.xl),
                    Wrap(spacing: IrxSpace.xl, runSpacing: IrxSpace.md, children: [
                      _HeroStat(value: '${widget.totalListings}', label: 'published listings'),
                      _HeroStat(value: '${widget.locations}', label: 'pickup locations'),
                      const _HeroStat(value: '0 €', label: 'fees in the pilot'),
                    ]),
                  ],
                ]),
              ),
              if (!narrow) ...[
                const SizedBox(width: IrxSpace.xxl),
                const Expanded(flex: 4, child: _HeroArt()),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.controller, required this.onSubmit});
  final TextEditingController controller;
  final void Function([String?]) onSubmit;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < IrxBreakpoints.mobile;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: IrxColors.surface, borderRadius: BorderRadius.circular(IrxRadius.surface)),
      child: Row(children: [
        const SizedBox(width: 10),
        Icon(Icons.search, color: IrxColors.slate),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            onSubmitted: (v) => onSubmit(v),
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 16),
            decoration: const InputDecoration(
              hintText: 'Reference, part name or brand — e.g. 6205-2RS',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
            ),
          ),
        ),
        FilledButton(
          onPressed: () => onSubmit(),
          child: narrow ? const Icon(Icons.arrow_forward) : const Text('Search parts'),
        ),
      ]),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 13)),
      ]);
}

class _HeroArt extends StatelessWidget {
  const _HeroArt();

  @override
  Widget build(BuildContext context) {
    Widget tile(String kind, String ref) => Container(
          decoration: BoxDecoration(color: IrxColors.brandInkSoft, borderRadius: BorderRadius.circular(IrxRadius.surface)),
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: PartIllustration(kind: kind)),
            const SizedBox(height: 8),
            Text(ref, style: irxMono(size: 12, color: IrxColors.mint)),
          ]),
        );
    return AspectRatio(
      aspectRatio: 1,
      child: Column(children: [
        Expanded(child: Row(children: [Expanded(child: tile('bearing', '6205-2RS')), const SizedBox(width: 12), Expanded(child: tile('belt', 'HTD 5M-450'))])),
        const SizedBox(height: 12),
        Expanded(child: Row(children: [Expanded(child: tile('motor', 'IE3 · 1.1 kW')), const SizedBox(width: 12), Expanded(child: tile('valve', 'DN25 PN63'))])),
      ]),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({required this.data});
  final _HomeData data;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SectionTitle(
        title: 'Browse by category',
        action: TextButton(onPressed: () => context.go('/catalogue'), child: const Text('Full catalogue →')),
      ),
      LayoutBuilder(builder: (context, c) {
        final cols = (c.maxWidth / 230).floor().clamp(2, 6);
        final w = (c.maxWidth - 12 * (cols - 1)) / cols;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final cat in data.categories)
            SizedBox(width: w, child: _CategoryTile(category: cat, count: data.counts[cat.id] ?? 0)),
        ]);
      }),
      const SizedBox(height: IrxSpace.xxl),
      _SectionTitle(
        title: 'Recently added stock',
        subtitle: 'New listings with units available now',
        action: TextButton(
          onPressed: () => context.go('/catalogue'),
          child: const Text('See all →'),
        ),
      ),
      PartGrid(parts: data.recent),
      const SizedBox(height: IrxSpace.xxl),
      _SectionTitle(title: 'Pickup near you', subtitle: 'Distances from ${'Barcelona'} city centre · collect the same day'),
      Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: wide ? 360 : double.infinity,
            child: SurfaceCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(children: [
                for (final l in data.locations)
                  ListTile(
                    leading: Icon(Icons.place_outlined, color: IrxColors.green),
                    title: Text(l.city, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${formatDistance(l.km)} · ${l.count} listings'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go(Uri(
                      path: '/catalogue',
                      queryParameters: CatalogQuery(maxDistanceKm: (l.km + 0.5).ceilToDouble(), sort: CatalogSort.distance)
                          .toQueryParameters(),
                    ).toString()),
                  ),
              ]),
            ),
          ),
          SizedBox(width: wide ? IrxSpace.lg : 0, height: wide ? 0 : IrxSpace.lg),
          if (wide) Expanded(child: PartGrid(parts: data.nearby, maxColumns: 2)) else PartGrid(parts: data.nearby, maxColumns: 2),
        ],
      ),
      const SizedBox(height: IrxSpace.xxl),
      _SectionTitle(title: 'How an exchange works'),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth > 820 ? 3 : 1;
        final w = (c.maxWidth - 16 * (cols - 1)) / cols;
        Widget step(String n, String title, String text) => SizedBox(
              width: w,
              child: SurfaceCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  MonoLabel('Step $n', color: IrxColors.green),
                  const SizedBox(height: 8),
                  Text(title, style: t.titleMedium),
                  const SizedBox(height: 6),
                  Text(text, style: t.bodyMedium?.copyWith(color: IrxColors.slate)),
                ]),
              ),
            );
        return Wrap(spacing: 16, runSpacing: 16, children: [
          step('1', 'Match the exact reference',
              'Search by manufacturer code. IRX shows only what suppliers list — it never suggests "equivalent" parts.'),
          step('2', 'Request availability',
              'Send quantity and preferred pickup date. A request is not a purchase and does not reserve stock until the supplier accepts.'),
          step('3', 'Pay, collect, done',
              'Once the supplier approves, you pay (simulated in this demo) and the request is confirmed. After pickup the supplier confirms the handover and the exchange is completed.'),
        ]);
      }),
    ]);
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle, this.action});
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: IrxSpace.md),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.headlineSmall),
            if (subtitle != null) Text(subtitle!, style: t.bodySmall),
          ]),
        ),
        ?action,
      ]),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.count});
  final Category category;
  final int count;

  @override
  Widget build(BuildContext context) => Material(
        color: IrxColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IrxRadius.surface),
          side: BorderSide(color: IrxColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go('/catalogue?category=${category.slug}'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              SizedBox(width: 52, height: 52, child: PartIllustration(kind: category.icon)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(category.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('$count listings', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            ]),
          ),
        ),
      );
}
