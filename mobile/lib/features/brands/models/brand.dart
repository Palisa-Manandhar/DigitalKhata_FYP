class Brand {
  const Brand({
    required this.id,
    required this.name,
    this.active = true,
    this.productCount = 0,
    this.inCategory = false,
  });
  factory Brand.fromJson(Map<String, dynamic> j) => Brand(
    id: j['id'],
    name: j['name'],
    active: j['isActive'],
    productCount: j['productCount'] ?? 0,
    inCategory: j['inCategory'] == true,
  );
  final String id, name;
  final bool active, inCategory;
  final int productCount;
  String get label => active ? name : '$name (inactive)';
}

typedef BrandPage = ({List<Brand> items, int total});
typedef BrandQuery = ({
  String search,
  String status,
  int page,
  String category,
});
