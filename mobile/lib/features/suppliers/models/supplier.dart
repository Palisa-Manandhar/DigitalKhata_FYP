import '../../products/models/product_display.dart';

String delivery(int days) => days == 0
    ? 'Same day'
    : days == 1
    ? '1 day'
    : '$days days';
String usual(int days) => days == 0
    ? 'Usually delivers same day'
    : 'Usually delivers in ${delivery(days)}';
final nepaliPhone = RegExp(r'^(9[78]\d{8}|0\d{8,9})$');

class Supplier {
  Supplier.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      name = j['name'],
      phone = j['phone'],
      contact = j['contactPerson'],
      alt = j['altPhone'],
      address = j['address'],
      pan = j['panVatNumber'],
      notes = j['notes'],
      measured = j['measuredLeadTimeDays'],
      measuredCount = j['measuredCount'] ?? 0,
      days = j['defaultLeadTimeDays'],
      active = j['isActive'],
      count = j['productCount'] ?? 0,
      products = [
        for (final p in j['products'] ?? []) SupplierProduct.fromJson(p),
      ];
  final String id, name, phone;
  final String? contact, alt, address, pan, notes;
  final num? measured;
  final int measuredCount;
  final int days, count;
  final bool active;
  final List<SupplierProduct> products;
}

class SupplierProduct {
  SupplierProduct.fromJson(Map<String, dynamic> j)
    : supplierId = j['supplierId'],
      productId = j['productId'],
      name = productDisplayName(j),
      days = j['leadTimeDays'],
      effective = j['effectiveLeadTimeDays'],
      cost = j['lastCostPaisa'],
      preferred = j['isPreferred'],
      active = j['isActive'] ?? true,
      productCost = j['productCostPaisa'],
      unit = j['unit'],
      stock = j['stockQuantity'];
  final String supplierId, productId, name;
  final bool active;
  final int? productCost;
  final String? unit;
  final num? stock;
  final int? days, cost;
  final int effective;
  final bool preferred;
}

typedef SuppliersPage = ({List<Supplier> items, int total});
