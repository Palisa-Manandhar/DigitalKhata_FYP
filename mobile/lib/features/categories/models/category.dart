class Category {
  const Category(this.id, this.name, this.productCount);
  Category.fromJson(Map<String, dynamic> json)
    : this(json['id'], json['name'], json['productCount']);
  final String id, name;
  final int productCount;
}
