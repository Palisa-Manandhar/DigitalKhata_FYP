import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money_format.dart';
import '../products/models/product.dart';
import '../shop/widgets/shop_states.dart';
import 'performance.dart';
import 'sales.dart';

class PerformanceScreen extends ConsumerStatefulWidget {
  const PerformanceScreen({super.key});
  @override
  ConsumerState<PerformanceScreen> createState() => _PerformanceState();
}

class _PerformanceState extends ConsumerState<PerformanceScreen> {
  DateTimeRange? range;
  Breakdown by = Breakdown.category;
  String? unit;
  final date = DateFormat('yyyy-MM-dd');
  final label = DateFormat('d MMM yyyy');
  Future<void> choose() async {
    final today = nepalTime(DateTime.now());
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(today.year, today.month, today.day),
      initialDateRange: range,
    );
    if (mounted && selected != null) {
      setState(() {
        range = selected;
        unit = null;
      });
    }
  }

  String quantities(Map<String, int> values) => values.entries
      .map((e) {
        final value = e.value / 1000;
        return '${quantityText(value)} ${unitLabel(e.key, value)}';
      })
      .join(' · ');
  Widget group(PerformanceGroup g, Breakdown level, int depth) {
    final next = depth == 0
        ? (by == Breakdown.category ? Breakdown.brand : Breakdown.category)
        : Breakdown.product;
    final title = Text(
      g.dimension.name,
      style: TextStyle(
        fontWeight: depth == 0 ? FontWeight.bold : FontWeight.w600,
        color: navy,
      ),
    );
    final stats = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatMoney(g.revenue),
          style: const TextStyle(color: tealDark, fontWeight: FontWeight.bold),
        ),
        Text(
          'Sold  ${quantities(g.sold)}',
          style: const TextStyle(color: navy),
        ),
        Text(
          'In stock now  ${quantities(g.available)}',
          style: const TextStyle(color: muted),
        ),
      ],
    );
    if (level == Breakdown.product) {
      return ListTile(title: title, subtitle: stats);
    }
    return ExpansionTile(
      title: title,
      subtitle: stats,
      childrenPadding: const EdgeInsets.only(left: 12),
      children: [
        for (final child in PerformanceGroup.rank(g.lines, next, unit))
          group(child, next, depth + 1),
      ],
    );
  }

  Widget controls(Set<String> options, List<PerformanceGroup> groups) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SegmentedButton<Breakdown>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: Breakdown.category, label: Text('Categories')),
            ButtonSegment(value: Breakdown.brand, label: Text('Brands')),
            ButtonSegment(value: Breakdown.product, label: Text('Products')),
          ],
          selected: {by},
          onSelectionChanged: (v) => setState(() => by = v.first),
        ),
        DropdownButtonFormField<String>(
          initialValue: unit ?? '',
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Rank by',
            filled: true,
            fillColor: white,
          ),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Revenue · all units'),
            ),
            for (final u in units.keys.where(
              (u) => options.contains(u) || u == unit,
            ))
              DropdownMenuItem(
                value: u,
                child: Text('Quantity sold · ${unitLabel(u, 2)}'),
              ),
          ],
          onChanged: (v) => setState(() => unit = v == '' ? null : v),
        ),
        if (groups.every((g) => g.revenue == 0))
          const Text(
            'No sales for this selection.',
            style: TextStyle(color: muted),
          ),
        if (groups.isNotEmpty)
          Text(
            by == Breakdown.product
                ? 'Stock shows current availability.'
                : 'Expand a row to see ${by == Breakdown.category ? "brands" : "categories"} and products.',
            style: const TextStyle(color: muted),
          ),
        const SizedBox.shrink(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final period = (
      from: range == null ? null : date.format(range!.start),
      to: range == null ? null : date.format(range!.end),
    );
    final provider = performanceProvider(period);
    return Scaffold(
      backgroundColor: mint,
      appBar: AppBar(title: const Text('Sales performance')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: choose,
                      icon: const Icon(Icons.date_range),
                      label: Text(
                        range == null
                            ? 'All dates'
                            : '${label.format(range!.start)} – ${label.format(range!.end)}',
                      ),
                    ),
                  ),
                  if (range != null)
                    IconButton(
                      tooltip: 'All dates',
                      onPressed: () => setState(() {
                        range = null;
                        unit = null;
                      }),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ref
                  .watch(provider)
                  .when(
                    loading: () => const ShopLoading(),
                    error: (e, _) =>
                        ShopError(e, () => ref.invalidate(provider)),
                    data: (lines) {
                      final options = lines.map((l) => l.unit).toSet();
                      final groups = PerformanceGroup.rank(lines, by, unit);
                      return RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(provider);
                        },
                        child: ListView.builder(
                          key: ValueKey((by, period, unit)),
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                          itemCount: groups.length + 1,
                          itemBuilder: (context, i) {
                            if (i == 0) {
                              return controls(options, groups);
                            }
                            final g = groups[i - 1];
                            return Card(
                              key: ValueKey(g.dimension.id),
                              color: white,
                              child: group(g, by, 0),
                            );
                          },
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
