import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';
import '../../categories/providers/category_provider.dart';
import '../../brands/screens/brands_screen.dart';
import '../../brands/providers/brand_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  const FilterSheet(
    this.filter, {
    super.key,
    this.lockBrand = false,
    this.restock = false,
  });
  final ProductFilter filter;
  final bool lockBrand, restock;
  @override
  State<FilterSheet> createState() => _FilterState();
}

class _FilterState extends State<FilterSheet> {
  late ProductFilter f = widget.filter;
  String? chosen;
  Future<void> choose() async {
    final brand = await pickBrand(context, filter: true, category: f.category);
    if (!mounted || brand == null) return;
    setState(() {
      f = f.copy(brand: brand.id);
      chosen = brand.name;
    });
  }

  Widget field(
    String title,
    String current,
    Map<String, String> options,
    ValueChanged<String> change,
  ) => DropdownButtonFormField<String>(
    initialValue: current,
    isExpanded: true,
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
          if (widget.restock)
            Consumer(
              builder: (context, ref, _) {
                final cats = ref.watch(categoriesProvider);
                if (cats.hasError) {
                  return TextButton(
                    onPressed: () => ref.invalidate(categoriesProvider),
                    child: const Text('Retry categories'),
                  );
                }
                return field('Category', f.category, {
                  '': 'All categories',
                  if (f.category.isNotEmpty) f.category: 'Selected category',
                  for (final c in cats.value ?? const []) c.id: c.name,
                }, (v) => f = f.copy(category: v));
              },
            ),
          if (!widget.lockBrand)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Brand'),
              subtitle: Consumer(
                builder: (context, ref, _) {
                  if (f.brand.isEmpty) return const Text('All brands');
                  if (f.brand == 'UNBRANDED') return const Text('Unbranded');
                  if (chosen != null) return Text(chosen!);
                  return Text(
                    ref.watch(brandProvider(f.brand)).value?.label ??
                        'Selected brand',
                  );
                },
              ),
              trailing: const Icon(Icons.expand_more),
              onTap: choose,
            ),
          field(
            'Stock status',
            f.stock,
            widget.restock
                ? const {
                    '': 'Low and out of stock',
                    'LOW': 'Running low',
                    'OUT': 'Out of stock',
                  }
                : stockOptions,
            (v) => f = f.copy(stock: v),
          ),
          if (!widget.restock)
            field(
              'Visibility',
              f.status,
              visibilityOptions,
              (v) => f = f.copy(status: v),
            ),
          if (!widget.restock)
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
