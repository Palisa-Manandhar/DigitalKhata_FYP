import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';

const stockOptions = {
  '': 'All stock',
  'IN_STOCK': 'In stock',
  'LOW': 'Running low',
  'OUT': 'Out of stock',
};
const visibilityOptions = {
  'ACTIVE': 'Active',
  'INACTIVE': 'Inactive',
  'ALL': 'All products',
};
const sortOptions = {
  'NAME': 'Name',
  'STOCK_LOW_FIRST': 'Lowest stock first',
  'NEWEST': 'Newest',
  'PRICE': 'Price',
};

class FilterSheet extends StatefulWidget {
  const FilterSheet(this.filter, {super.key});
  final ProductFilter filter;
  @override
  State<FilterSheet> createState() => _FilterState();
}

class _FilterState extends State<FilterSheet> {
  late ProductFilter f = widget.filter;
  Widget field(
    String title,
    String current,
    Map<String, String> options,
    ValueChanged<String> change,
  ) => DropdownButtonFormField<String>(
    initialValue: current,
    decoration: InputDecoration(labelText: title),
    items: [
      for (final e in options.entries)
        DropdownMenuItem(value: e.key, child: Text(e.value)),
    ],
    onChanged: (v) => setState(() => change(v!)),
  );
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          const Text(
            'Filters',
            style: TextStyle(
              color: navy,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          field(
            'Stock status',
            f.stock,
            stockOptions,
            (v) => f = f.copy(stock: v),
          ),
          field(
            'Visibility',
            f.status,
            visibilityOptions,
            (v) => f = f.copy(status: v),
          ),
          field('Sort by', f.sort, sortOptions, (v) => f = f.copy(sort: v)),
          FilledButton(
            onPressed: () => Navigator.pop(context, f),
            child: const Text('Apply filters'),
          ),
        ],
      ),
    ),
  );
}
