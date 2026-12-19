import '../../inventory/data/inventory_repository.dart';
import '../../products/models/product.dart';
// SAMPLE DATA - replace with API in later phases
import '../models/dashboard_data.dart';
import 'dashboard_repository.dart';

class SampleDashboardRepository implements DashboardRepository {
  const SampleDashboardRepository(this.repo);
  final InventoryRepository repo;
  @override
  Future<DashboardData> load() async {
    final rows = (await repo.low()).expand((group) => group.items).toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));
    return DashboardData(
      today: 2450000,
      yesterday: 2190000,
      bills: 34,
      owed: 14280000,
      late: 1820000,
      lateCustomers: 3,
      lowStock: rows.length,
      collect: [
        CollectItem('Bikash Shrestha', 14, 1245000),
        CollectItem('Nabin Adhikari', 21, 460000, previouslyLate: true),
        CollectItem('Pasang Sherpa', 7, 820000),
      ],
      restock: [
        for (final p in rows.take(3))
          RestockItem(
            p.name,
            p.stock,
            unitLabel(p.unit, p.stock),
            p.id,
            p.suggested,
            p.days != null,
          ),
      ],
      week: [
        DaySales('Sun', 1920000),
        DaySales('Mon', 2240000),
        DaySales('Tue', 2810000),
        DaySales('Wed', 2130000),
        DaySales('Thu', 2680000),
        DaySales('Fri', 3150000),
        DaySales('Today', 2450000),
      ],
      recent: [
        RecentSale('Bikash Shrestha', '10:42', 'on udhaar', 325000),
        RecentSale('Sunita Thapa', '10:15', 'paid by Fonepay', 184000),
        RecentSale('Rajesh Hamal', '9:50', 'paid cash', 65000),
      ],
    );
  }
}
