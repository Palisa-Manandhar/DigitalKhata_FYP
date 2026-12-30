import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';
import '../models/product_display.dart';
import '../../brands/models/brand.dart';
import '../../brands/screens/brands_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/product_list_provider.dart';
import '../providers/product_detail_provider.dart';
import '../data/product_repository.dart';

import '../../../core/utils/money_format.dart';
import '../../categories/providers/category_provider.dart';
import '../../categories/widgets/category_name_sheet.dart';
import '../widgets/adjust_stock_sheet.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.product});
  final Product? product;
  @override
  ConsumerState<ProductFormScreen> createState() => _FormState();
}

class _FormState extends ConsumerState<ProductFormScreen> {
  final form = GlobalKey<FormState>();
  Product? get p => widget.product;
  late String unit = p?.unit ?? 'PIECE', category = p?.categoryId ?? '';
  late Brand? brand = p?.brand;
  late String packUnit = p?.packUnit ?? '';
  late final fields = <String, TextEditingController>{
    'name': TextEditingController(text: p?.name),
    'price': TextEditingController(
      text: p == null ? '' : paisaToRupees(p!.price),
    ),
    'cost': TextEditingController(
      text: p?.cost == null ? '' : paisaToRupees(p!.cost!),
    ),
    'alert': TextEditingController(
      text: p == null ? '' : quantityText(p!.level),
    ),
    'sku': TextEditingController(text: p?.sku),
    'variant': TextEditingController(text: p?.variant),
    'packSize': TextEditingController(
      text: p?.packSize == null ? '' : quantityText(p!.packSize!),
    ),
    'opening': TextEditingController(),
  };
  bool dirty = false, busy = false;
  String? error;
  String value(String key) => fields[key]!.text.trim();
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void change() => setState(() {
    dirty = true;
    error = null;
  });
  Future<void> discard() async {
    if (busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) Navigator.pop(context);
  }

  Future<void> choose(String? v) async {
    if (v == null) return;
    if (v == 'new') {
      final before = ref.read(categoriesProvider).value ?? [];
      final result = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const CategoryNameSheet(),
      );
      if (!mounted || result == null) return;
      try {
        final after = await ref.refresh(categoriesProvider.future);
        if (!mounted) return;
        category = after.firstWhere((c) => !before.any((b) => b.id == c.id)).id;
      } catch (_) {
        if (mounted) setState(() => error = 'Please select your new category');
        return;
      }
    } else {
      category = v;
    }
    change();
  }

  String? validate(String key) {
    final v = value(key);
    if (key == 'name') {
      return v.length < 2 || v.length > 80 ? 'Use 2–80 characters' : null;
    }
    if (key == 'variant') {
      return v.length > 80 ? 'Use at most 80 characters' : null;
    }
    if (key == 'packSize') {
      if (v.isEmpty && packUnit.isEmpty) return null;
      if (packUnit.isEmpty) return 'Choose a pack unit';
      final size = quantityInput(v, packUnit);
      if (size == null || size <= 0) {
        return packUnit == 'PIECE'
            ? 'Enter whole pieces above zero'
            : 'Enter a size above zero, up to 3 decimals';
      }
      return null;
    }
    if (key == 'sku') return v.length > 80 ? 'Use at most 80 characters' : null;
    if (v.isEmpty && key != 'price') return null;
    if (key == 'price' || key == 'cost') {
      final money = rupeesToPaisa(v);
      if (money == null) return 'Enter rupees with up to 2 decimal places';
      if (key == 'price' && (money == 0 || money > 100000000)) {
        return 'Enter Rs. 0.01 to 10,00,000';
      }
      if (money > 2147483647) return 'Cost is too high';
    } else if (quantityInput(v, unit) == null) {
      return fractional(unit)
          ? 'Use up to 3 decimals, zero or above'
          : 'Enter a whole number, zero or above';
    }
    return null;
  }

  Widget field(String key, String title, {bool numeric = true}) =>
      TextFormField(
        controller: fields[key],
        onChanged: (_) => change(),
        validator: (_) => validate(key),
        keyboardType: numeric
            ? TextInputType.numberWithOptions(
                decimal:
                    key == 'packSize' ||
                    key == 'price' ||
                    key == 'cost' ||
                    fractional(unit),
              )
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: title,
          errorMaxLines: 4,
          border: const OutlineInputBorder(),
          filled: true,
          fillColor: white,
        ),
      );
  Future<void> save() async {
    if (!form.currentState!.validate()) {
      setState(() => error = 'Check the highlighted fields');
      return;
    }
    if (p == null && category.isEmpty) {
      setState(() => error = 'Select a category for this product');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(productsProvider).save({
        'name': value('name'),
        if (category.isNotEmpty) 'categoryId': category,
        'brandId': brand?.id,
        'variant': value('variant').isEmpty ? null : value('variant'),
        'packSize': packUnit.isEmpty
            ? null
            : quantityInput(value('packSize'), packUnit),
        'packUnit': packUnit.isEmpty ? null : packUnit,
        'unit': unit,
        'sellingPricePaisa': rupeesToPaisa(value('price')),
        'costPricePaisa': rupeesToPaisa(value('cost')),
        'sku': value('sku').isEmpty ? null : value('sku'),
        'lowStockLevel': quantityInput(value('alert'), unit) ?? 0,
        if (p == null)
          'openingStock': quantityInput(value('opening'), unit) ?? 0,
      }, p?.id);
      if (mounted) {
        refreshStock(ref, id: p?.id);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = productError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider);
    final current = p == null
        ? null
        : ref.watch(productDetailProvider(p!.id)).value ?? p;
    final price = rupeesToPaisa(value('price')),
        cost = rupeesToPaisa(value('cost'));
    return PopScope(
      canPop: !dirty && !busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) discard();
      },
      child: Scaffold(
        backgroundColor: mint,
        appBar: AppBar(title: Text(p == null ? 'Add product' : 'Edit product')),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        field('name', 'Product name', numeric: false),
                        if (cats.hasError)
                          TextButton(
                            onPressed: () => ref.invalidate(categoriesProvider),
                            child: const Text('Retry categories'),
                          ),
                        InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isDense: true,
                              isExpanded: true,
                              value: category.isEmpty ? null : category,
                              hint: Text(
                                p == null ? 'Select category' : 'Uncategorised',
                              ),
                              items: [
                                for (final c in cats.value ?? const [])
                                  DropdownMenuItem<String>(
                                    value: c.id,
                                    child: Text(c.name),
                                  ),
                                if (category.isNotEmpty &&
                                    !(cats.value ?? []).any(
                                      (c) => c.id == category,
                                    ))
                                  DropdownMenuItem(
                                    value: category,
                                    child: Text(p?.category ?? 'Loading…'),
                                  ),
                                const DropdownMenuItem(
                                  value: 'new',
                                  child: Text(
                                    '+ New category',
                                    style: TextStyle(color: tealDark),
                                  ),
                                ),
                              ],
                              onChanged: cats.hasValue && !busy ? choose : null,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: busy
                              ? null
                              : () async {
                                  FocusScope.of(context).unfocus();
                                  final selected = await pickBrand(
                                    context,
                                    category: category,
                                  );
                                  if (!mounted || selected == null) return;
                                  brand = selected.id.isEmpty ? null : selected;
                                  change();
                                },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Brand (optional)',
                              border: OutlineInputBorder(),
                              filled: true,
                              fillColor: white,
                              suffixIcon: Icon(Icons.expand_more),
                            ),
                            child: Text(brand?.label ?? 'No brand'),
                          ),
                        ),
                        const Text(
                          'Selling unit',
                          style: TextStyle(
                            color: navy,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final u in units.keys)
                              ChoiceChip(
                                label: Text(u),
                                selected: unit == u,
                                showCheckmark: false,
                                selectedColor: mintDeep,
                                onSelected: (_) {
                                  unit = u;
                                  change();
                                },
                              ),
                          ],
                        ),
                        field('price', 'Selling price (Rs.)'),
                        field('cost', 'Cost price (Rs., optional)'),
                        if (cost != null && price != null && cost > price)
                          const Text(
                            'Cost is higher than the selling price. Please check both.',
                            style: TextStyle(color: lowAmber),
                          ),
                        field('alert', 'Low stock alert level'),
                        field('sku', 'Code/barcode (optional)', numeric: false),
                        field('variant', 'Variant (optional)', numeric: false),
                        const Text(
                          'Pack size describes one selling unit. Stock uses the selling unit.',
                          style: TextStyle(color: muted),
                        ),
                        field('packSize', 'Pack size (optional)'),
                        DropdownButtonFormField<String>(
                          initialValue: packUnit,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Pack unit',
                            filled: true,
                            fillColor: white,
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('None'),
                            ),
                            for (final e in packUnits.entries)
                              DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value),
                              ),
                          ],
                          onChanged: (v) {
                            packUnit = v ?? '';
                            change();
                          },
                        ),
                        if (current == null)
                          field('opening', 'Opening stock')
                        else
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Current stock: ${current.amount(current.stock)}',
                              ),
                              TextButton(
                                onPressed: () => adjustStock(context, current),
                                child: const Text('Adjust stock'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (error != null)
                      Text(error!, style: const TextStyle(color: lateRed)),
                    FilledButton(
                      onPressed: busy ? null : save,
                      style: FilledButton.styleFrom(
                        backgroundColor: teal,
                        minimumSize: const Size(0, 50),
                      ),
                      child: Text(busy ? 'Saving…' : 'Save product'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
