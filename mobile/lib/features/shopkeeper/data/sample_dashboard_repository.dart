// SAMPLE DATA - replace with API in later phases
import '../models/dashboard_data.dart';
import 'dashboard_repository.dart';

class SampleDashboardRepository implements DashboardRepository {
  const SampleDashboardRepository();
  @override
  Future<DashboardData> load() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return const DashboardData(
      today: 2450000,
      yesterday: 2190000,
      bills: 34,
      owed: 14280000,
      late: 1820000,
      lateCustomers: 3,
      lowStock: 8,
      collect: [
        CollectItem('Bikash Shrestha', 14, 1245000),
        CollectItem('Nabin Adhikari', 21, 460000, previouslyLate: true),
        CollectItem('Pasang Sherpa', 7, 820000),
      ],
      restock: [
        RestockItem('Amul Butter 500g', 0, 'pcs', 0, 12),
        RestockItem('Taichin Basmati 25kg', 4, 'sacks', 2, 10),
        RestockItem('Dhara Mustard Oil 1L', 6, 'bottles', 3, 15),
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
