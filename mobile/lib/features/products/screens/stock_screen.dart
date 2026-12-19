import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/product_list_provider.dart';
import '../providers/product_detail_provider.dart';
import '../data/product_repository.dart';

import 'dart:async';

import '../../categories/providers/category_provider.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/product_row.dart';
import '../widgets/stock_summary_strip.dart';
import 'product_form_screen.dart';
import 'product_detail_screen.dart';

class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key});
  @override
  ConsumerState<StockScreen> createState() => _StockState();
}

class _StockState extends ConsumerState<StockScreen> {
  final search = TextEditingController();
  final scroll = ScrollController();
  Timer? timer;
  ProductFilter filter = const ProductFilter();
  int pages = 1;
  @override
  void dispose() {
    timer?.cancel();
    scroll.dispose();
    search.dispose();
    super.dispose();
  }

  void apply(ProductFilter f) {
    timer?.cancel();
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      filter = f.copy(search: search.text.trim());
      pages = 1;
    });
  }

  void open(Widget screen) => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute(builder: (_) => screen));
  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider);
    final summary = ref.watch(summaryProvider);
    final items = <Product>[];
    int total = 0;
    Object? failure;
    bool loading = false;
    for (int i = 1; i <= pages; i++) {
      final result = ref.watch(productListProvider((filter: filter, page: i)));
      if (result.hasError) {
        failure = result.error;
        break;
      }
      if (!result.hasValue) {
        loading = true;
        break;
      }
      items.addAll(result.requireValue.items);
      total = result.requireValue.total;
    }
    final more = items.length < total;
    final filtered = filter != const ProductFilter();
    return Scaffold(
      backgroundColor: mint,
      resizeToAvoidBottomInset: false,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new-product',
        backgroundColor: teal,
        foregroundColor: white,
        onPressed: () => open(const ProductFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            apply(filter);
            refreshStock(ref);
            try {
              await ref.read(
                productListProvider((filter: filter, page: 1)).future,
              );
            } catch (_) {
              /* Render retry below. */
            }
          },
          child: ListView.builder(
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 100),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: items.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Stock',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.bold,
                          fontSize: 28,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: search,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Search products or code',
                          filled: true,
                          fillColor: white,
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) {
                          timer?.cancel();
                          timer = Timer(
                            const Duration(milliseconds: 400),
                            () => apply(filter),
                          );
                        },
                      ),
                      if (summary.hasValue)
                        StockSummaryStrip(
                          summary.requireValue,
                          (v) => apply(filter.copy(stock: v, status: 'ACTIVE')),
                        ),
                      if (summary.hasError)
                        TextButton(
                          onPressed: () => ref.invalidate(summaryProvider),
                          child: const Text('Retry stock summary'),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              underline: const SizedBox(),
                              value: filter.category,
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('All categories'),
                                ),
                                for (final c in cats.value ?? const [])
                                  DropdownMenuItem<String>(
                                    value: c.id,
                                    child: Text(
                                      c.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                if (filter.category != '' &&
                                    !(cats.value ?? []).any(
                                      (c) => c.id == filter.category,
                                    ))
                                  DropdownMenuItem(
                                    value: filter.category,
                                    child: const Text('Selected category'),
                                  ),
                              ],
                              onChanged: (v) => apply(filter.copy(category: v)),
                            ),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.tune),
                            label: const Text('Filters'),
                            onPressed: () async {
                              final f =
                                  await showModalBottomSheet<ProductFilter>(
                                    context: context,
                                    isScrollControlled: true,
                                    builder: (_) => FilterSheet(filter),
                                  );
                              if (mounted && f != null) apply(f);
                            },
                          ),
                          if (filtered)
                            TextButton(
                              onPressed: () {
                                search.clear();
                                apply(const ProductFilter());
                              },
                              child: const Text('Clear'),
                            ),
                        ],
                      ),
                      if (cats.hasError)
                        TextButton(
                          onPressed: () => ref.invalidate(categoriesProvider),
                          child: const Text('Retry categories'),
                        ),
                      if (filtered)
                        Text(
                          [
                            if (filter.stock != '') stockOptions[filter.stock]!,
                            if (filter.status != 'ACTIVE')
                              visibilityOptions[filter.status]!,
                            if (filter.sort != 'NAME')
                              sortOptions[filter.sort]!,
                          ].join(' · '),
                          style: const TextStyle(color: tealDark),
                        ),
                    ],
                  ),
                );
              }
              if (index <= items.length) {
                final p = items[index - 1];
                return Column(
                  children: [
                    ProductRow(p, onTap: () => open(ProductDetailScreen(p.id))),
                    const Divider(height: 1, color: divider),
                  ],
                );
              }
              if (failure != null) {
                return TextButton(
                  onPressed: () {
                    apply(filter);
                    ref.invalidate(productListProvider);
                  },
                  child: Text('${productError(failure)} Retry'),
                );
              }
              if (more && !loading) {
                final current = pages;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && pages == current && scroll.hasClients) {
                    setState(() => pages++);
                  }
                });
              }
              if (loading || more) {
                return const Center(child: CircularProgressIndicator());
              }
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      filter.search.isNotEmpty
                          ? "Nothing matches '${filter.search}'"
                          : filtered
                          ? 'No matching products'
                          : 'Add your first product',
                      style: const TextStyle(color: slate, fontSize: 17),
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }
}
