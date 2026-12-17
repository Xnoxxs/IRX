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

/// Full catalogue. Filter state lives in the URL, so every search is
/// shareable, survives reloads and the back button restores it.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.query});
  final CatalogQuery query;

  @override
  State<CatalogScreen> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogScreen> {
  AsyncData<CatalogPage> _page = const AsyncData.loading();
  List<Category> _categories = const [];
  late final _search = TextEditingController(text: widget.query.search);
  bool _listView = false;
  int _requestSeq = 0;

  CatalogQuery get q => widget.query;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_page.isLoading && _requestSeq == 0) _load();
  }

  @override
  void didUpdateWidget(CatalogScreen old) {
    super.didUpdateWidget(old);
    if (old.query.toQueryParameters().toString() != q.toQueryParameters().toString()) {
      if (_search.text != q.search) _search.text = q.search;
      _load();
    }
  }

  Future<void> _load() async {
    final seq = ++_requestSeq;
    final repo = context.services.catalog;
    setState(() => _page = const AsyncData.loading());
    try {
      final cats = await repo.categories();
      final page = await repo.search(q);
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _categories = cats;
        _page = AsyncData.data(page);
      });
    } catch (e) {
      if (mounted && seq == _requestSeq) setState(() => _page = AsyncData.failure(describeError(e)));
    }
  }

  void _apply(CatalogQuery next) =>
      context.go(Uri(path: '/catalogue', queryParameters: next.toQueryParameters()).toString());

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;
    final t = Theme.of(context).textTheme;
    final cat = _categories.where((c) => c.slug == q.categorySlug).firstOrNull;
    return PageBody(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageHeader(
          eyebrow: 'Catalogue',
          title: cat?.name ?? 'Surplus industrial parts',
          subtitle: 'Published listings from Catalan suppliers · distances from Barcelona city centre · prices excl. VAT',
        ),
        _Toolbar(
          controller: _search,
          query: q,
          listView: _listView,
          onSearch: (v) => _apply(q.copyWith(search: v)),
          onSort: (s) => _apply(q.copyWith(sort: s)),
          onToggleView: () => setState(() => _listView = !_listView),
          onOpenFilters: wide
              ? null
              : () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (c) => DraggableScrollableSheet(
                      expand: false,
                      initialChildSize: 0.85,
                      builder: (c, scroll) => SingleChildScrollView(
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                        child: _FilterPanel(
                          query: q,
                          categories: _categories,
                          onChanged: (n) {
                            Navigator.pop(c);
                            _apply(n);
                          },
                        ),
                      ),
                    ),
                  ),
        ),
        const SizedBox(height: IrxSpace.md),
        _ActiveFilters(query: q, categories: _categories, onChanged: _apply),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (wide) ...[
            SizedBox(
              width: 264,
              child: SurfaceCard(
                padding: const EdgeInsets.all(IrxSpace.md),
                child: _FilterPanel(query: q, categories: _categories, onChanged: _apply),
              ),
            ),
            const SizedBox(width: IrxSpace.lg),
          ],
          Expanded(
            child: _page.isLoading
                ? const LoadingView(label: 'Searching listings…')
                : _page.error != null
                    ? ErrorView(message: _page.error!, onRetry: _load)
                    : _Results(
                        page: _page.value!,
                        listView: _listView,
                        onPage: (p) => _apply(q.copyWith(page: p)),
                        onReset: () => _apply(const CatalogQuery()),
                        textTheme: t,
                      ),
          ),
        ]),
      ]),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.controller,
    required this.query,
    required this.listView,
    required this.onSearch,
    required this.onSort,
    required this.onToggleView,
    this.onOpenFilters,
  });

  final TextEditingController controller;
  final CatalogQuery query;
  final bool listView;
  final ValueChanged<String> onSearch;
  final ValueChanged<CatalogSort> onSort;
  final VoidCallback onToggleView;
  final VoidCallback? onOpenFilters;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < IrxBreakpoints.mobile;
    final search = TextField(
      controller: controller,
      onSubmitted: onSearch,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search by reference, part name, brand or pickup town',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close),
                onPressed: () {
                  controller.clear();
                  onSearch('');
                },
              ),
      ),
    );
    final sort = DropdownButtonHideUnderline(
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: IrxColors.line),
          borderRadius: BorderRadius.circular(IrxRadius.control),
        ),
        child: DropdownButton<CatalogSort>(
          value: query.sort,
          icon: const Icon(Icons.expand_more),
          items: [for (final s in CatalogSort.values) DropdownMenuItem(value: s, child: Text(s.label))],
          onChanged: (s) => s == null ? null : onSort(s),
        ),
      ),
    );
    final buttons = [
      if (onOpenFilters != null)
        OutlinedButton.icon(
          onPressed: onOpenFilters,
          icon: const Icon(Icons.tune, size: 18),
          label: Text(query.activeFilterCount == 0 ? 'Filters' : 'Filters (${query.activeFilterCount})'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
        ),
      sort,
      IconButton.outlined(
        tooltip: listView ? 'Show as cards' : 'Show as table',
        onPressed: onToggleView,
        style: IconButton.styleFrom(side: const BorderSide(color: IrxColors.line), minimumSize: const Size(48, 48)),
        icon: Icon(listView ? Icons.grid_view : Icons.view_list),
      ),
    ];
    if (narrow) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        search,
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: buttons),
      ]);
    }
    return Row(children: [
      Expanded(child: search),
      for (final b in buttons) ...[const SizedBox(width: 8), b],
    ]);
  }
}

class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.query, required this.categories, required this.onChanged});
  final CatalogQuery query;
  final List<Category> categories;
  final ValueChanged<CatalogQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    if (!query.hasFilters) return const SizedBox.shrink();
    final chips = <Widget>[
      if (query.search.isNotEmpty)
        InputChip(label: Text('“${query.search}”'), onDeleted: () => onChanged(query.copyWith(search: ''))),
      if (query.categorySlug != null)
        InputChip(
          label: Text(categories.where((c) => c.slug == query.categorySlug).firstOrNull?.name ?? query.categorySlug!),
          onDeleted: () => onChanged(query.copyWith(categorySlug: null)),
        ),
      if (query.minPrice != null || query.maxPrice != null)
        InputChip(
          label: Text('€${query.minPrice?.toStringAsFixed(0) ?? '0'} – ${query.maxPrice == null ? 'any' : '€${query.maxPrice!.toStringAsFixed(0)}'}'),
          onDeleted: () => onChanged(query.copyWith(minPrice: null, maxPrice: null)),
        ),
      for (final c in query.conditions)
        InputChip(label: Text(c.label), onDeleted: () => onChanged(query.copyWith(conditions: {...query.conditions}..remove(c)))),
      if (query.minAvailable != null)
        InputChip(label: Text('≥ ${query.minAvailable} units'), onDeleted: () => onChanged(query.copyWith(minAvailable: null))),
      if (query.maxDistanceKm != null)
        InputChip(label: Text('≤ ${query.maxDistanceKm!.toStringAsFixed(0)} km'), onDeleted: () => onChanged(query.copyWith(maxDistanceKm: null))),
      TextButton(onPressed: () => onChanged(CatalogQuery(sort: query.sort)), child: const Text('Clear all')),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: IrxSpace.md),
      child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: chips),
    );
  }
}

class _FilterPanel extends StatefulWidget {
  const _FilterPanel({required this.query, required this.categories, required this.onChanged});
  final CatalogQuery query;
  final List<Category> categories;
  final ValueChanged<CatalogQuery> onChanged;

  @override
  State<_FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<_FilterPanel> {
  late final _min = TextEditingController(text: widget.query.minPrice?.toStringAsFixed(0) ?? '');
  late final _max = TextEditingController(text: widget.query.maxPrice?.toStringAsFixed(0) ?? '');
  late final _qty = TextEditingController(text: widget.query.minAvailable?.toString() ?? '');

  @override
  void didUpdateWidget(_FilterPanel old) {
    super.didUpdateWidget(old);
    _min.text = widget.query.minPrice?.toStringAsFixed(0) ?? '';
    _max.text = widget.query.maxPrice?.toStringAsFixed(0) ?? '';
    _qty.text = widget.query.minAvailable?.toString() ?? '';
  }

  CatalogQuery get q => widget.query;

  void _applyNumbers() {
    final min = double.tryParse(_min.text.replaceAll(',', '.'));
    final max = double.tryParse(_max.text.replaceAll(',', '.'));
    final qty = int.tryParse(_qty.text);
    widget.onChanged(q.copyWith(
      minPrice: min,
      maxPrice: max,
      minAvailable: (qty != null && qty > 0) ? qty : null,
    ));
  }

  Widget _heading(String s) => Padding(
        padding: const EdgeInsets.only(top: IrxSpace.md, bottom: IrxSpace.xs),
        child: MonoLabel(s),
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('Filters', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
        if (q.hasFilters)
          TextButton(onPressed: () => widget.onChanged(CatalogQuery(sort: q.sort)), child: const Text('Reset')),
      ]),
      _heading('Category'),
      RadioGroup<String?>(
        groupValue: q.categorySlug,
        onChanged: (v) => widget.onChanged(q.copyWith(categorySlug: v)),
        child: Column(children: [
          _radio(null, 'All categories'),
          for (final c in widget.categories) _radio(c.slug, c.name),
        ]),
      ),
      _heading('Condition'),
      for (final c in PartCondition.values)
        CheckboxListTile(
          dense: true,
          visualDensity: VisualDensity.compact,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: q.conditions.contains(c),
          title: Text(c.label),
          onChanged: (v) {
            final next = {...q.conditions};
            v == true ? next.add(c) : next.remove(c);
            widget.onChanged(q.copyWith(conditions: next));
          },
        ),
      _heading('Unit price (€)'),
      Row(children: [
        Expanded(child: TextField(controller: _min, decoration: const InputDecoration(hintText: 'Min'), keyboardType: TextInputType.number, onSubmitted: (_) => _applyNumbers())),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('–')),
        Expanded(child: TextField(controller: _max, decoration: const InputDecoration(hintText: 'Max'), keyboardType: TextInputType.number, onSubmitted: (_) => _applyNumbers())),
      ]),
      _heading('Units available, at least'),
      TextField(controller: _qty, decoration: const InputDecoration(hintText: 'e.g. 3'), keyboardType: TextInputType.number, onSubmitted: (_) => _applyNumbers()),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: _applyNumbers, child: const Text('Apply price & quantity')),
      _heading('Pickup distance from Barcelona'),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final km in [null, 15.0, 25.0, 35.0, 50.0])
          ChoiceChip(
            label: Text(km == null ? 'Any' : '≤ ${km.toStringAsFixed(0)} km'),
            selected: q.maxDistanceKm == km,
            onSelected: (_) => widget.onChanged(q.copyWith(maxDistanceKm: km)),
          ),
      ]),
    ]);
  }

  Widget _radio(String? value, String label) => RadioListTile<String?>(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: EdgeInsets.zero,
        value: value,
        title: Text(label),
      );
}

class _Results extends StatelessWidget {
  const _Results({required this.page, required this.listView, required this.onPage, required this.onReset, required this.textTheme});
  final CatalogPage page;
  final bool listView;
  final ValueChanged<int> onPage;
  final VoidCallback onReset;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    if (page.items.isEmpty) {
      return SurfaceCard(
        child: MessageView(
          icon: Icons.manage_search,
          title: page.total == 0 && !page.query.hasFilters ? 'No listings published yet' : 'No listings match',
          message: page.query.search.isNotEmpty
              ? 'No published listing matches “${page.query.search}” with these filters. Check the reference for typos or remove filters. IRX does not suggest substitute references.'
              : 'Try widening the distance or price range, or clear the filters.',
          action: page.query.hasFilters ? FilledButton(onPressed: onReset, child: const Text('Clear all filters')) : null,
        ),
      );
    }
    final from = (page.query.page - 1) * CatalogQuery.pageSize + 1;
    final to = from + page.items.length - 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: IrxSpace.sm),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '${page.total} listings', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          TextSpan(text: '  ·  showing $from–$to', style: textTheme.bodySmall),
        ])),
      ),
      if (listView) _PartTable(parts: page.items) else PartGrid(parts: page.items, maxColumns: 3),
      if (page.pageCount > 1) ...[
        const SizedBox(height: IrxSpace.lg),
        _Pager(current: page.query.page, count: page.pageCount, onPage: onPage),
      ],
    ]);
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.current, required this.count, required this.onPage});
  final int current;
  final int count;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        children: [
          OutlinedButton(onPressed: current > 1 ? () => onPage(current - 1) : null, child: const Text('← Previous')),
          for (var i = 1; i <= count; i++)
            i == current
                ? FilledButton(onPressed: null, style: FilledButton.styleFrom(disabledBackgroundColor: IrxColors.ink, disabledForegroundColor: Colors.white, minimumSize: const Size(44, 44)), child: Text('$i'))
                : OutlinedButton(onPressed: () => onPage(i), style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)), child: Text('$i')),
          OutlinedButton(onPressed: current < count ? () => onPage(current + 1) : null, child: const Text('Next →')),
        ],
      );
}

/// Dense comparison table, modelled on the HW2 prototype listing view.
class _PartTable extends StatelessWidget {
  const _PartTable({required this.parts});
  final List<Part> parts;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 1100;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            const Expanded(flex: 5, child: MonoLabel('Part / reference')),
            const Expanded(flex: 3, child: MonoLabel('Pickup')),
            if (!compact) const Expanded(flex: 2, child: MonoLabel('Condition')),
            const Expanded(flex: 2, child: MonoLabel('Available')),
            const Expanded(flex: 2, child: Align(alignment: Alignment.centerRight, child: MonoLabel('Unit price'))),
          ]),
        ),
        for (final p in parts) ...[
          const Divider(),
          InkWell(
            onTap: () => context.go('/parts/${p.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                Expanded(
                  flex: 5,
                  child: Row(children: [
                    SizedBox(width: 52, height: 52, child: PartIllustration(kind: p.illustration, imageUrl: p.primaryImageUrl)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${p.brand} · ${p.reference}', maxLines: 1, overflow: TextOverflow.ellipsis, style: irxMono(size: 12, color: IrxColors.slate)),
                      ]),
                    ),
                  ]),
                ),
                Expanded(
                  flex: 3,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.pickupCity, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(formatDistance(p.distanceKm), style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
                if (!compact) Expanded(flex: 2, child: Text(p.condition.label)),
                Expanded(
                  flex: 2,
                  child: Text(pluralUnits(p.quantityAvailable),
                      style: TextStyle(color: p.inStock ? IrxColors.ink : IrxColors.danger, fontWeight: FontWeight.w600)),
                ),
                Expanded(
                  flex: 2,
                  child: Text(formatEuro(p.unitPrice), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ]),
            ),
          ),
        ],
      ]),
    );
  }
}
