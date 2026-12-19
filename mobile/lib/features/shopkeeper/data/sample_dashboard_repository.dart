import '../../products/data/product_repository.dart';
import '../../products/models/product.dart';
// SAMPLE DATA - replace with API in later phases
import '../models/dashboard_data.dart';
import 'dashboard_repository.dart';

class SampleDashboardRepository implements DashboardRepository {
  const SampleDashboardRepository(this.repo);
  final ProductRepository repo;
  @override
  Future<DashboardData> load() async {
    final pages = await Future.wait([
      for (final status in ['LOW', 'OUT'])
        repo.list(
          ProductFilter(stock: status, sort: 'STOCK_LOW_FIRST'),
          size: 3,
        ),
    ]);
    final rows = pages.expand((page) => page.items).toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));
    return DashboardData(
      today: 2450000,
      yesterday: 2190000,
      bills: 34,
      owed: 14280000,
      late: 1820000,
      lateCustomers: 3,
      lowStock: pages.first.total + pages.last.total,
      collect: [
        CollectItem('Bikash Shrestha', 14, 1245000),
        CollectItem('Nabin Adhikari', 21, 460000, previouslyLate: true),
        CollectItem('Pasang Sherpa', 7, 820000),
      ],
      // Temporary reorder rule until purchase and sales data are available.
      restock: [
        for (final p in rows.take(3))
          RestockItem(
            p.name,
            p.stock,
            p.unitFor(p.stock),
            null,
            2 * p.level - p.stock,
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
