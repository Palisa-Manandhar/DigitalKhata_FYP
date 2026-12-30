import '../../inventory/data/inventory_repository.dart';
import '../../products/models/product.dart';
import '../models/dashboard_data.dart';
import 'dashboard_repository.dart';
import '../../sales/sales.dart';

import 'package:intl/intl.dart';

class InventoryDashboardRepository implements DashboardRepository {
  const InventoryDashboardRepository(this.repo);
  final InventoryRepository repo;
  @override
  Future<DashboardData> load() async {
    final rows = (await repo.low()).expand((group) => group.items).toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));
    final bills = await repo.sales();
    final today = shopDay(nepalTime(DateTime.now()));
    Iterable<Bill> day(int n) =>
        bills.where((b) => today.difference(shopDay(b.time)).inDays == n);
    final current = day(0);
    final late = bills.where((b) => b.status(today) == 'Overdue');
    final groups = late.byCustomer.values.toList()
      ..sort((a, b) => b.outstanding.compareTo(a.outstanding));
    return DashboardData(
      today: current.revenue,
      yesterday: day(1).revenue,
      bills: current.length,
      customers: current.map((b) => b.customer?.id ?? b.id).toSet().length,
      owed: bills.outstanding,
      late: late.outstanding,
      lateCustomers: groups.length,
      collect: [
        for (final group in groups.take(3))
          CollectItem(
            group.first.name,
            group
                .map((b) => today.difference(b.due!).inDays)
                .reduce((a, b) => a > b ? a : b),
            group.outstanding,
            phone: group.first.customer!.phone,
          ),
      ],
      recent: [
        for (final b in current.take(3))
          RecentSale(
            b.name,
            DateFormat('h:mm a').format(b.time),
            b.paymentLabel,
            b.total,
          ),
      ],
      week: [
        for (int i = 6; i >= 0; i--)
          DaySales(
            DateFormat('EEE').format(today.subtract(Duration(days: i))),
            day(i).revenue,
          ),
      ],

      lowStock: rows.length,
      restock: [
        for (final p in rows.take(3))
          RestockItem(
            p.name,
            p.stock,
            unitLabel(p.unit, p.stock),
            p.id,
            p.suggested,
            p.days != null,
            p.classification,
          ),
      ],
    );
  }
}
