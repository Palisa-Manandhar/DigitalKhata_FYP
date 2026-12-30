import '../../brands/models/brand.dart';
import '../../suppliers/models/supplier.dart';
import 'product_display.dart';

const units = {
  'PIECE': 'piece',
  'PACKET': 'packet',
  'KG': 'kg',
  'GRAM': 'g',
  'LITRE': 'litre',
  'ML': 'ml',
  'BOTTLE': 'bottle',
  'SACK': 'sack',
  'DOZEN': 'dozen',
  'BOX': 'box',
};
bool fractional(String unit) =>
    const ['KG', 'GRAM', 'LITRE', 'ML'].contains(unit);
String unitLabel(String unit, num quantity) {
  final label = units[unit]!;
  if (quantity == 1 || const ['KG', 'GRAM', 'ML', 'DOZEN'].contains(unit)) {
    return label;
  }
  return unit == 'BOX' ? 'boxes' : '${label}s';
}

String quantityText(num n) =>
    n.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
num? quantityInput(String text, String unit) {
  if (!RegExp(r'^\d{1,9}(\.\d{1,3})?$').hasMatch(text.trim())) return null;
  final n = num.parse(text.trim());
  return fractional(unit) || n % 1 == 0 ? n : null;
}

class Product {
  Product.fromJson(Map<String, dynamic> j)
    : preferred = j['preferredSupplier'] == null
          ? null
          : SupplierProduct.fromJson(j['preferredSupplier']),
      id = j['id'],
      name = j['name'],
      displayName = productDisplayName(j),
      brand = j['brand'] == null ? null : Brand.fromJson(j['brand']),
      variant = j['variant'],
      packSize = packNumber(j['packSize']),
      packUnit = j['packUnit'],
      unit = j['unit'],
      category = j['category']?['name'],
      categoryId = j['categoryId'],
      sku = j['sku'],
      price = j['sellingPricePaisa'],
      cost = j['costPricePaisa'],
      stock = j['stockQuantity'],
      level = j['lowStockLevel'],
      status = j['stockStatus'],
      active = j['isActive'],
      movements = [
        for (final m in j['movements'] ?? []) StockMovement.fromJson(m),
      ];
  final Brand? brand;
  final String displayName;
  final String? variant, packUnit;
  final num? packSize;
  final SupplierProduct? preferred;
  final String id, name, unit, status;
  final String? category, categoryId, sku;
  final int price;
  final int? cost;
  final num stock, level;
  final bool active;
  final List<StockMovement> movements;
  String get classification =>
      '${category ?? "Uncategorised"} · ${brand?.label ?? "Unbranded"}';
  String get label => units[unit]!;
  String unitFor(num n) => unitLabel(unit, n);
  String amount(num n) => '${quantityText(n)} ${unitFor(n)}';
}

class StockMovement {
  StockMovement.fromJson(Map<String, dynamic> j)
    : snapshotName = j['productSnapshot'] == null
          ? null
          : productDisplayName(j['productSnapshot']),
      snapshotUnit = j['productSnapshot']?['unit'],
      change = j['change'],
      balance = j['balanceAfter'],
      date = DateTime.parse(j['createdAt']).toLocal(),
      receipt = j['purchase'] == null
          ? null
          : 'Received from ${j["purchase"]["supplier"]["name"]} (${j["purchase"]["purchaseNumber"]})',
      reason = j['reason'],
      note = j['note'];
  final num change, balance;
  final DateTime date;
  final String reason;
  final String? note, receipt, snapshotUnit, snapshotName;
  String get description {
    if (receipt != null) return receipt!;
    if (reason == 'OPENING') return 'Opening stock';
    final why = reason.startsWith('ADJUSTMENT_')
        ? 'other'
        : reason.toLowerCase().replaceAll('_', ' ');
    return '${change > 0 ? 'Added' : 'Removed'}: $why';
  }
}

class ProductFilter {
  const ProductFilter({
    this.search = '',
    this.category = '',
    this.brand = '',
    this.stock = '',
    this.status = 'ACTIVE',
    this.sort = 'NAME',
  });
  final String search, category, brand, stock, status, sort;
  ProductFilter copy({
    String? search,
    String? category,
    String? brand,
    String? stock,
    String? status,
    String? sort,
  }) => ProductFilter(
    search: search ?? this.search,
    category: category ?? this.category,
    brand: brand ?? this.brand,
    stock: stock ?? this.stock,
    status: status ?? this.status,
    sort: sort ?? this.sort,
  );
  Map<String, String> get query => {
    if (search.isNotEmpty) 'search': search,
    if (category.isNotEmpty) 'categoryId': category,
    if (brand.isNotEmpty) 'brandId': brand,
    if (stock.isNotEmpty) 'stockStatus': stock,
    'status': status,
    'sort': sort,
  };
  @override
  bool operator ==(Object other) =>
      other is ProductFilter &&
      other.search == search &&
      other.category == category &&
      other.brand == brand &&
      other.stock == stock &&
      other.status == status &&
      other.sort == sort;
  @override
  int get hashCode => Object.hash(search, category, brand, stock, status, sort);
}

typedef ProductPage = ({List<Product> items, int total});
typedef StockSummary = ({int total, int low, int out, int value});
