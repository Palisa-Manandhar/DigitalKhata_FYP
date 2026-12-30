import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/supplier.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/supplier_list_provider.dart';
import '../providers/supplier_detail_provider.dart';
import '../data/supplier_repository.dart';

import '../../../core/utils/money_format.dart';
import '../../products/models/product.dart';
import '../../products/providers/product_list_provider.dart';
import 'lead_time_field.dart';

Future<void> showLink(
  BuildContext context, {
  Supplier? supplier,
  Product? product,
  SupplierProduct? link,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) =>
      LinkProductSheet(supplier: supplier, product: product, link: link),
);

class LinkProductSheet extends ConsumerStatefulWidget {
  const LinkProductSheet({super.key, this.supplier, this.product, this.link});
  final Supplier? supplier;
  final Product? product;
  final SupplierProduct? link;
  @override
  ConsumerState<LinkProductSheet> createState() => _LinkState();
}

class _LinkState extends ConsumerState<LinkProductSheet> {
  late Supplier? supplier = widget.supplier;
  Product? product;
  late SupplierProduct? link = widget.link;
  late bool preferred = link?.preferred ?? (widget.product != null),
      overrideTime = link?.days != null;
  late int days = link?.days ?? supplier?.days ?? 2;
  final cost = TextEditingController();
  bool busy = false;
  String search = '';
  int page = 1;
  String? error;
  @override
  void initState() {
    super.initState();
    setCost();
  }

  void setCost() {
    cost.text = link?.cost == null ? '' : paisaToRupees(link!.cost!);
  }

  @override
  void dispose() {
    cost.dispose();
    super.dispose();
  }

  Future<void> save({bool remove = false}) async {
    final price = rupeesToPaisa(cost.text);
    if (!remove &&
        cost.text.trim().isNotEmpty &&
        (price == null || price > 2147483647)) {
      setState(() => error = 'Enter a valid price in rupees');
      return;
    }
    setState(() => busy = true);
    try {
      final pid = widget.product?.id ?? link?.productId ?? product!.id;
      await ref
          .read(supplierRepositoryProvider)
          .link(
            supplier!.id,
            pid,
            remove
                ? null
                : {
                    'leadTimeDays': overrideTime ? days : null,
                    'lastCostPaisa': price,
                    'isPreferred': preferred,
                  },
            edit: link != null,
          );
      if (mounted) {
        refreshSuppliers(ref);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = supplierError(e);
        });
      }
    }
  }

  Widget picker() {
    final choosingSupplier = widget.product != null;
    final links = choosingSupplier
        ? ref.watch(productSuppliersProvider(widget.product!.id))
        : null;
    if (links != null && !links.hasValue) {
      if (links.hasError) {
        return TextButton(
          onPressed: () =>
              ref.invalidate(productSuppliersProvider(widget.product!.id)),
          child: const Text('Retry supplier links'),
        );
      }
      return const LinearProgressIndicator();
    }
    Widget results(int total, List<Widget> rows) => Column(
      children: [
        if (rows.isEmpty) const Text('No matches'),
        ...rows,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
    Widget loading() => const LinearProgressIndicator();
    Widget failed(Object e, StackTrace stack) => TextButton(
      onPressed: () {
        ref.invalidate(productListProvider);
        ref.invalidate(supplierListProvider);
      },
      child: Text('${supplierError(e)} Retry'),
    );
    return Column(
      children: [
        TextField(
          decoration: InputDecoration(
            labelText: choosingSupplier
                ? 'Search suppliers'
                : 'Search products',
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (v) => setState(() {
            search = v.trim();
            page = 1;
          }),
        ),
        if (choosingSupplier)
          ref
              .watch(
                supplierListProvider((
                  search: search,
                  status: 'ACTIVE',
                  page: page,
                )),
              )
              .when(
                loading: loading,
                error: failed,
                data: (data) => results(data.total, [
                  for (final s in data.items)
                    ListTile(
                      title: Text(s.name),
                      subtitle: Text(usual(s.days)),
                      onTap: () => setState(() {
                        supplier = s;
                        link = links!.requireValue
                            .where((l) => l.supplierId == s.id)
                            .firstOrNull;
                        preferred = link?.preferred ?? true;
                        days = link?.days ?? s.days;
                        overrideTime = link?.days != null;
                        setCost();
                      }),
                    ),
                ]),
              )
        else
          ref
              .watch(
                productListProvider((
                  filter: ProductFilter(search: search),
                  page: page,
                )),
              )
              .when(
                loading: loading,
                error: failed,
                data: (data) => results(data.total, [
                  for (final p in data.items)
                    ListTile(
                      title: Text('${p.displayName} · ${p.label}'),
                      onTap: () => setState(() {
                        product = p;
                        link = supplier!.products
                            .where((l) => l.productId == p.id)
                            .firstOrNull;
                        preferred = link?.preferred ?? false;
                        days = link?.days ?? supplier!.days;
                        overrideTime = link?.days != null;
                        setCost();
                      }),
                    ),
                ]),
              ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready =
        supplier != null &&
        (link != null || product != null || widget.product != null);
    return PopScope(
      canPop: !busy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Text(
                widget.product?.displayName ?? widget.supplier!.name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              if (!ready)
                picker()
              else ...[
                Text(
                  widget.product != null
                      ? supplier!.name
                      : product?.displayName ?? link!.name,
                  style: const TextStyle(fontSize: 18, color: tealDark),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Different delivery time'),
                  subtitle: Text('Usual time: ${delivery(supplier!.days)}'),
                  value: overrideTime,
                  onChanged: (v) => setState(() => overrideTime = v),
                ),
                if (overrideTime)
                  LeadTimeField(days, (v) => setState(() => days = v)),
                TextField(
                  controller: cost,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Last price (Rs., optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Preferred supplier'),
                  value: preferred,
                  onChanged: (v) => setState(() => preferred = v),
                ),
                if (error != null)
                  Text(error!, style: const TextStyle(color: lateRed)),
                FilledButton(
                  onPressed: busy ? null : () => save(),
                  child: const Text('Save link'),
                ),
                if (link != null)
                  TextButton(
                    onPressed: busy ? null : () => save(remove: true),
                    child: const Text(
                      'Unlink',
                      style: TextStyle(color: lateRed),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
