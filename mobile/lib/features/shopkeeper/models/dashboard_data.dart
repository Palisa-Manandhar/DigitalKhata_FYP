// All monetary values are integer paisa.
class DashboardData {
  const DashboardData({
    this.today = 0,
    this.yesterday = 0,
    this.bills = 0,
    this.customers = 0,
    this.owed = 0,
    this.late = 0,
    this.lateCustomers = 0,
    this.lowStock = 0,
    this.collect = const [],
    this.restock = const [],
    this.week = const [],
    this.recent = const [],
  });
  final int today,
      yesterday,
      bills,
      customers,
      owed,
      late,
      lateCustomers,
      lowStock;
  final List<CollectItem> collect;
  final List<RestockItem> restock;
  final List<DaySales> week;
  final List<RecentSale> recent;
  int get weekTotal => week.fold(0, (sum, day) => sum + day.amount);
}

class CollectItem {
  const CollectItem(
    this.name,
    this.daysLate,
    this.amount, {
    this.phone,
    this.previouslyLate = false,
  });
  final String name;
  final int daysLate, amount;
  final String? phone;
  final bool previouslyLate;
}

class RestockItem {
  const RestockItem(
    this.name,
    this.remaining,
    this.unit,
    this.productId,
    this.order,
    this.hasSupplier,
    this.classification,
  );
  final String name, unit, classification;
  final num remaining, order;
  final String productId;
  final bool hasSupplier;
}

class DaySales {
  const DaySales(this.label, this.amount);
  final String label;
  final int amount;
}

class RecentSale {
  const RecentSale(this.name, this.time, this.payment, this.amount);
  final String name, time, payment;
  final int amount;
}
