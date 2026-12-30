import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/product_list_provider.dart';
import '../providers/product_detail_provider.dart';
import '../data/product_repository.dart';

import 'dart:async';

import '../../categories/providers/category_provider.dart';
import '../../brands/providers/brand_provider.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/product_row.dart';
import '../../inventory/widgets/inventory_summary.dart';
import '../../inventory/screens/low_stock_screen.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../purchases/screens/purchases_screen.dart';
import 'product_form_screen.dart';
import 'product_detail_screen.dart';

class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key, this.brandId});
  final String? brandId;
  @override
  ConsumerState<StockScreen> createState() => _StockState();
}

class _StockState extends ConsumerState<StockScreen> {
  final search = TextEditingController();
  final scroll = ScrollController();
  Timer? timer;
  late final initialFilter = widget.brandId == null
      ? const ProductFilter()
      : ProductFilter(brand: widget.brandId!, status: 'ALL');
  late ProductFilter filter = initialFilter;
  int pages = 1, tab = 0;
  String initialStatus = '';
  void select(String key) {
    setState(() {
      tab = key == 'ORDERED' ? 2 : 0;
      initialStatus = key == 'ORDERED' ? key : '';
    });
    if (tab == 0) {
      search.clear();
      apply(
        ProductFilter(
          stock: key,
          category: filter.category,
          brand: filter.brand,
        ),
      );
    }
  }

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
    final summary = widget.brandId == null
        ? ref.watch(inventoryProvider)
        : null;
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
    final filtered = filter != initialFilter;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          if (summary != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Stock',
                    style: TextStyle(
                      color: navy,
                      fontWeight: FontWeight.bold,
                      fontSize: 26,
                    ),
                  ),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: tealDark,
                      selectedForegroundColor: white,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    segments: [
                      for (final e in [
                        'All stock',
                        'Running low',
                        'Purchases',
                      ].indexed)
                        ButtonSegment(
                          value: e.$1,
                          label: FittedBox(child: Text(e.$2)),
                        ),
                    ],
                    selected: {tab},
                    onSelectionChanged: (v) => setState(() {
                      tab = v.first;
                      initialStatus = '';
                    }),
                  ),
                  if (summary.hasValue)
                    InventorySummary(summary.requireValue, select),
                  if (summary.hasError)
                    TextButton(
                      onPressed: () => ref.invalidate(inventoryProvider),
                      child: const Text('Retry inventory summary'),
                    ),
                ],
              ),
            ),
          Expanded(
            child: tab == 1
                ? LowStockScreen(
                    initial: ProductFilter(
                      category: filter.category,
                      brand: filter.brand,
                    ),
                  )
                : tab == 2
                ? PurchasesScreen(
                    key: ValueKey(initialStatus),
                    initialStatus: initialStatus,
                  )
                : Scaffold(
                    backgroundColor: mint,
                    resizeToAvoidBottomInset: false,
                    floatingActionButton: widget.brandId != null
                        ? null
                        : FloatingActionButton.extended(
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
                              productListProvider((filter: filter, page: 1))
                                  .future,
                            );
                          } catch (_) {
                            /* Render retry below. */
                          }
                        },
                        child: ListView.builder(
                          controller: scroll,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 100),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: items.length + 2,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  18,
                                  18,
                                  6,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    TextField(
                                      controller: search,
                                      decoration: const InputDecoration(
                                        prefixIcon: Icon(Icons.search),
                                        hintText:
                                            'Name, category, brand or code',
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
                                    Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        SizedBox(
                                          width:
                                              MediaQuery.sizeOf(context).width *
                                              .38,
                                          child: DropdownButton<String>(
                                            isExpanded: true,
                                            underline: const SizedBox(),
                                            value: filter.category,
                                            items: [
                                              const DropdownMenuItem(
                                                value: '',
                                                child: Text('All categories'),
                                              ),
                                              for (final c
                                                  in cats.value ?? const [])
                                                DropdownMenuItem<String>(
                                                  value: c.id,
                                                  child: Text(
                                                    c.name,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              if (filter.category != '' &&
                                                  !(cats.value ?? []).any(
                                                    (c) =>
                                                        c.id == filter.category,
                                                  ))
                                                DropdownMenuItem(
                                                  value: filter.category,
                                                  child: const Text(
                                                    'Selected category',
                                                  ),
                                                ),
                                            ],
                                            onChanged: (v) =>
                                                apply(filter.copy(category: v)),
                                          ),
                                        ),
                                        TextButton.icon(
                                          icon: const Icon(Icons.tune),
                                          label: const Text('Filters'),
                                          onPressed: () async {
                                            final f =
                                                await showModalBottomSheet<
                                                  ProductFilter
                                                >(
                                                  context: context,
                                                  isScrollControlled: true,
                                                  builder: (_) => FilterSheet(
                                                    filter,
                                                    lockBrand:
                                                        widget.brandId != null,
                                                  ),
                                                );
                                            if (mounted && f != null) apply(f);
                                          },
                                        ),
                                        if (filtered)
                                          TextButton(
                                            onPressed: () {
                                              search.clear();
                                              apply(initialFilter);
                                            },
                                            child: const Text('Clear'),
                                          ),
                                      ],
                                    ),
                                    if (cats.hasError)
                                      TextButton(
                                        onPressed: () =>
                                            ref.invalidate(categoriesProvider),
                                        child: const Text('Retry categories'),
                                      ),
                                    if (filtered)
                                      Text(
                                        [
                                          if (filter.brand == 'UNBRANDED')
                                            'Unbranded'
                                          else if (filter.brand.isNotEmpty &&
                                              widget.brandId == null)
                                            ref
                                                    .watch(
                                                      brandProvider(
                                                        filter.brand,
                                                      ),
                                                    )
                                                    .value
                                                    ?.label ??
                                                'Brand selected',
                                          if (filter.stock != '')
                                            stockOptions[filter.stock]!,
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
                                  ProductRow(
                                    p,
                                    onTap: () =>
                                        open(ProductDetailScreen(p.id)),
                                  ),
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
                                if (mounted &&
                                    pages == current &&
                                    scroll.hasClients) {
                                  setState(() => pages++);
                                }
                              });
                            }
                            if (loading || more) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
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
                                        : widget.brandId == null
                                        ? 'Add your first product'
                                        : 'No products for this brand',
                                    style: const TextStyle(
                                      color: slate,
                                      fontSize: 17,
                                    ),
                                  ),
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
