const packUnits = {
  'GRAM': 'g',
  'KG': 'kg',
  'ML': 'ml',
  'LITRE': 'L',
  'PIECE': 'pcs',
};

num? packNumber(Object? value) =>
    value == null ? null : num.tryParse(value.toString());

String productDisplayName(Map<String, dynamic> row) {
  final name = (row['name'] as String).trim();
  final brand = (row['brand']?['name'] as String?)?.trim() ?? '';
  final variant = (row['variant'] as String?)?.trim() ?? '';
  final size = packNumber(row['packSize']);
  final unit = packUnits[row['packUnit']];
  final parts = <String>[name];
  bool contains(String text) => RegExp(
    r'(^|[^\p{L}\p{N}])' + RegExp.escape(text) + r'($|[^\p{L}\p{N}])',
    caseSensitive: false,
    unicode: true,
  ).hasMatch(parts.join(' '));
  if (brand.isNotEmpty && !contains(brand)) parts.insert(0, brand);
  if (variant.isNotEmpty && !contains(variant)) parts.add(variant);
  if (size != null && unit != null) {
    final amount = size.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    if (!contains('$amount $unit') && !contains('$amount$unit')) {
      parts.add('$amount $unit');
    }
  }
  return parts.join(' ');
}
