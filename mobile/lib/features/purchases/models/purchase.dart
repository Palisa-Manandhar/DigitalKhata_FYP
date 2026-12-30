import '../../products/models/product_display.dart';
import '../../../core/utils/nepali_date.dart';

String shortDate(DateTime date) => nepaliDate(date).split(', ').last;
DateTime? parseDate(String? s) =>
    s == null ? null : DateTime.parse(s).toLocal();

class Purchase {
  Purchase.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      number = j['purchaseNumber'],
      supplierId = j['supplierId'],
      supplier = j['supplier']['name'],
      status = j['status'],
      total = j['totalPaisa'],
      bill = j['supplierBillNo'],
      note = j['note'],
      created = parseDate(j['createdAt'])!,
      ordered = parseDate(j['orderedAt']),
      expected = parseDate(j['expectedAt']),
      received = parseDate(j['receivedAt']),
      items = [for (final i in j['items']) PurchaseItem.fromJson(i)];
  final String id, number, supplierId, supplier, status;
  final String? bill, note;
  final int total;
  final DateTime created;
  final DateTime? ordered, expected, received;
  final List<PurchaseItem> items;
  bool get editable => status == 'DRAFT' || status == 'ORDERED';
  String get label => switch (status) {
    'ORDERED' =>
      expected == null ? 'Ordered' : 'Expected ${shortDate(expected!)}',
    'RECEIVED' => 'Received ${shortDate(received!)}',
    'CANCELLED' => 'Cancelled',
    _ => 'Draft',
  };
}

class PurchaseItem {
  PurchaseItem.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      productId = j['productId'],
      name =
          productDisplayName(j['product']) +
          (j['hasProductSnapshot'] == false ? ' (current label)' : ''),
      unit = j['product']['unit'],
      ordered = j['orderedQuantity'],
      received = j['receivedQuantity'],
      cost = j['unitCostPaisa'],
      total = j['lineTotalPaisa'];
  final String id, productId, name, unit;
  final num ordered;
  final num? received;
  final int cost, total;
}

typedef PurchasePage = ({List<Purchase> items, int total});
