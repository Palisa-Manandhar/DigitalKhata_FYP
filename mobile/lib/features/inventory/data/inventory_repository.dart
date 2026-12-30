import '../../products/models/product_display.dart';
import '../../sales/sales.dart';
import '../../../core/api/api_client.dart';

class LowItem {
  LowItem.fromJson(Map<String, dynamic> j)
    : id = j['productId'],
      name = productDisplayName(j),
      classification =
          '${j["category"]?["name"] ?? "Uncategorised"} · ${j["brand"]?["name"] ?? "Unbranded"}',
      unit = j['unit'],
      stock = j['stockQuantity'],
      onOrder = j['onOrder'],
      suggested = j['suggestedQuantity'],
      days = j['effectiveLeadTimeDays'];
  final String id, name, unit, classification;
  final num stock, onOrder, suggested;
  final int? days;
}

class LowGroup {
  LowGroup.fromJson(Map<String, dynamic> j)
    : supplier = j['supplierName'],
      days = j['effectiveLeadTimeDays'],
      items = [for (final row in j['items']) LowItem.fromJson(row)];
  final String? supplier;
  final int? days;
  final List<LowItem> items;
}

typedef Inventory = ({int active, int low, int out, int incoming, int value});

class InventoryRepository {
  Future<List<Bill>> sales() async => (await SalesRepository(api).load()).bills;
  InventoryRepository(this.api);
  final ApiClient api;
  Future<List<LowGroup>> low([Map<String, String> filters = const {}]) async =>
      [
        for (final j in (await api.request(
          Uri(
            path: '/inventory/low-stock',
            queryParameters: filters.isEmpty ? null : filters,
          ).toString(),
        ))['groups'])
          LowGroup.fromJson(j),
      ];
  Future<Inventory> summary() async {
    final j = await api.request('/inventory/summary');
    return (
      active: j['activeProducts'] as int,
      low: j['lowCount'] as int,
      out: j['outCount'] as int,
      incoming: j['incomingPurchases']['count'] as int,
      value: j['stockValueAtCostPaisa'] as int,
    );
  }
}
