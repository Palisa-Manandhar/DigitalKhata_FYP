import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../products/models/product_display.dart';
import 'sales.dart';

typedef SalesPeriod = ({String? from, String? to});
final performanceProvider = FutureProvider.autoDispose
    .family<List<PerformanceLine>, SalesPeriod>((ref, period) async {
      final data = await ref
          .watch(salesRepositoryProvider)
          .performance(from: period.from, to: period.to);
      return [
        for (final row in data['sales'])
          PerformanceLine.fromJson(row, sale: true),
        for (final row in data['stock'])
          PerformanceLine.fromJson(row, sale: false),
      ];
    }, retry: (n, e) => null);

enum Breakdown { category, brand, product }

typedef Dimension = ({String id, String name});

class PerformanceLine {
  PerformanceLine.fromJson(Json row, {required bool sale})
    : this._(row, sale ? row['productSnapshot'] : row['product']);
  PerformanceLine._(Json row, Json item)
    : category = (
        id:
            (item.containsKey('categoryId')
                    ? item['categoryId'] ?? 'none'
                    : 'unknown')
                as String,
        name:
            (item['category']?['name'] ??
                    (item.containsKey('categoryId')
                        ? 'Uncategorised'
                        : 'Category not recorded'))
                as String,
      ),
      brand = (
        id: (item['brandId'] ?? 'none') as String,
        name: (item['brand']?['name'] ?? 'Unbranded') as String,
      ),
      product = (
        id: row['productId'] as String,
        name: productDisplayName(item),
      ),
      unit = item['unit'],
      sold = int.parse(row['soldMilli'] ?? '0'),
      available = int.parse(row['availableMilli'] ?? '0'),
      revenue = int.parse(row['revenuePaisa'] ?? '0');
  final Dimension category, brand, product;
  final String unit;
  final int sold, available, revenue;
  Dimension dimension(Breakdown by) => switch (by) {
    Breakdown.category => category,
    Breakdown.brand => brand,
    Breakdown.product => product,
  };
}

class PerformanceGroup {
  PerformanceGroup(this.dimension);
  final Dimension dimension;
  final List<PerformanceLine> lines = [];
  final Map<String, int> sold = {}, available = {};
  int revenue = 0;
  void add(PerformanceLine line) {
    lines.add(line);
    revenue += line.revenue;
    sold[line.unit] = (sold[line.unit] ?? 0) + line.sold;
    available[line.unit] = (available[line.unit] ?? 0) + line.available;
  }

  // Rank by money across different units, or by volume in one chosen unit.
  static List<PerformanceGroup> rank(
    Iterable<PerformanceLine> lines,
    Breakdown by,
    String? unit,
  ) {
    final groups = <String, PerformanceGroup>{};
    for (final l in lines) {
      if (unit != null && unit != l.unit) continue;
      final d = l.dimension(by);
      (groups[d.id] ??= PerformanceGroup(d)).add(l);
    }
    int score(PerformanceGroup g) => unit == null ? g.revenue : g.sold[unit]!;
    return groups.values.toList()..sort((a, b) {
      final order = score(b).compareTo(score(a));
      return order == 0 ? a.dimension.name.compareTo(b.dimension.name) : order;
    });
  }
}
