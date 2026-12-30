import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../suppliers/models/supplier.dart';
import '../../suppliers/providers/supplier_list_provider.dart';
import '../../products/models/product.dart';
import '../../products/providers/product_list_provider.dart';
import '../providers/purchase_draft_provider.dart';

Future<Supplier?> chooseSupplier(BuildContext context, {bool all = false}) =>
    showModalBottomSheet<Supplier>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AddItemSheet(all: all),
    );

class AddItemSheet extends ConsumerStatefulWidget {
  const AddItemSheet({super.key, this.supplier, this.all = false});
  final Supplier? supplier;
  final bool all;
  @override
  ConsumerState<AddItemSheet> createState() => _Picker();
}

class _Picker extends ConsumerState<AddItemSheet> {
  String search = '';
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final s = widget.supplier;
    final links = {
      for (final l in s?.products ?? <SupplierProduct>[]) l.productId: l,
    };
    Widget results(List<Widget> rows, int total) => ListView(
      children: [
        if (rows.isEmpty) const ListTile(title: Text('No matches')),
        ...rows,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (page > 1)
              TextButton(
                onPressed: () => setState(() => page--),
                child: const Text('Previous'),
              ),
            if (page * 20 < total)
              TextButton(
                onPressed: () => setState(() => page++),
                child: const Text('Next'),
              ),
          ],
        ),
      ],
    );
    Widget loading() => const Center(child: CircularProgressIndicator());
    Widget failed(Object e, StackTrace stack) => TextButton(
      onPressed: () {
        ref.invalidate(productListProvider);
        ref.invalidate(supplierListProvider);
      },
      child: const Text('Try again'),
    );
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: .85,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  decoration: InputDecoration(
                    labelText: s == null
                        ? 'Search suppliers'
                        : 'Search products',
                    prefixIcon: const Icon(Icons.search, color: tealDark),
                  ),
                  onChanged: (v) => setState(() {
                    search = v.trim();
                    page = 1;
                  }),
                ),
              ),
              Expanded(
                child: s == null
                    ? ref
                          .watch(
                            supplierListProvider((
                              search: search,
                              status: widget.all ? 'ALL' : 'ACTIVE',
                              page: page,
                            )),
                          )
                          .when(
                            loading: loading,
                            error: failed,
                            data: (data) => results([
                              for (final item in data.items)
                                ListTile(
                                  title: Text(item.name),
                                  subtitle: Text(usual(item.days)),
                                  onTap: () => Navigator.pop(context, item),
                                ),
                            ], data.total),
                          )
                    : ref
                          .watch(
                            productListProvider((
                              filter: ProductFilter(search: search),
                              page: page,
                            )),
                          )
                          .when(
                            loading: loading,
                            error: failed,
                            data: (data) {
                              final linked = links.values
                                  .where(
                                    (l) =>
                                        l.name.toLowerCase().contains(
                                          search.toLowerCase(),
                                        ) &&
                                        l.active,
                                  )
                                  .toList();
                              return results([
                                if (page == 1)
                                  for (final l in linked)
                                    ListTile(
                                      title: Text(l.name),
                                      subtitle: Text(
                                        '${units[l.unit]} · From this supplier',
                                        style: const TextStyle(color: tealDark),
                                      ),
                                      onTap: () => Navigator.pop(
                                        context,
                                        DraftLine(
                                          l.productId,
                                          l.name,
                                          l.unit!,
                                          l.cost ?? l.productCost ?? 0,
                                        ),
                                      ),
                                    ),
                                for (final p in data.items)
                                  if (!linked.any((l) => l.productId == p.id))
                                    ListTile(
                                      title: Text(p.displayName),
                                      subtitle: Text(p.label),
                                      onTap: () => Navigator.pop(
                                        context,
                                        DraftLine(
                                          p.id,
                                          p.displayName,
                                          p.unit,
                                          links[p.id]?.cost ?? p.cost ?? 0,
                                        ),
                                      ),
                                    ),
                              ], data.total);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
