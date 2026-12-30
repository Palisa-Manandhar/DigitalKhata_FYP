import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money_format.dart';
import '../customers/models/customer.dart';
import '../customers/providers/customer_provider.dart';
import '../products/data/product_repository.dart';
import '../products/models/product.dart';
import '../products/providers/product_list_provider.dart';
import '../products/providers/product_detail_provider.dart';
import 'sales.dart';

final catalogProvider = FutureProvider.autoDispose((ref) async {
  final repo = ref.watch(productsProvider);
  final result = <Product>[];
  for (int page = 1; ; page++) {
    final data = await repo.list(const ProductFilter(), page: page, size: 50);
    result.addAll(data.items);
    if (result.length >= data.total || data.items.isEmpty) break;
  }
  return result.where((p) => p.stock > 0).toList();
}, retry: (n, e) => null);

class CartLine {
  CartLine(this.product)
    : price = product.price,
      quantity = product.stock < 1 ? product.stock : 1;
  final Product product;
  int quantityVersion = 0;
  int? price;
  num? quantity;
  int get total =>
      ((BigInt.from(((quantity ?? 0) * 1000).round()) *
                      BigInt.from(price ?? 0) +
                  BigInt.from(500)) ~/
              BigInt.from(1000))
          .toInt();
  bool get valid =>
      quantity != null &&
      quantity! > 0 &&
      quantity! <= product.stock &&
      price != null &&
      price! > 0 &&
      price! <= 2147483647 &&
      total > 0;
}

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, this.credit = false});
  final bool credit;
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutState();
}

class _CheckoutState extends ConsumerState<CheckoutScreen> {
  final cart = <String, CartLine>{};
  final requestId = requestKey();
  Customer? customer;
  late String mode = widget.credit ? 'Credit' : 'Cash';
  String method = 'CASH', error = '', paid = '';
  DateTime? due;
  bool busy = false;
  bool get validLines => cart.values.every((l) => l.valid);
  bool get ready => cart.isNotEmpty && validLines;
  int get total => validLines ? cart.values.fold(0, (v, l) => v + l.total) : 0;
  int? get tendered => switch (mode) {
    'Credit' => 0,
    'Digital' => total,
    'Cash' when paid.isEmpty => total,
    _ => rupeesToPaisa(paid),
  };
  bool get credit => mode == 'Partial' || mode == 'Credit';
  Future<void> save() async {
    if (busy) return;
    void fail(String msg) => setState(() => error = msg);
    if (!ready) {
      return fail('Check quantities, available stock and prices.');
    }
    if (total > 9007199254740991) {
      return fail('Total too large');
    }
    if (credit && (customer == null || due == null)) {
      return fail('Choose a customer and a due date.');
    }
    if (mode == 'Cash' && tendered == null) {
      return fail('Enter cash in rupees with up to two decimal places.');
    }
    if (tendered == null ||
        mode == 'Partial' && (tendered! <= 0 || tendered! >= total)) {
      return fail('Enter a valid partial payment below the total.');
    }
    if (!credit && tendered! < total) {
      return fail('Use Partial to leave a balance.');
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final bill = await ref.read(salesRepositoryProvider).save({
        'requestId': requestId,
        if (customer != null) 'customerId': customer!.id,
        if (credit) 'dueDate': DateFormat('yyyy-MM-dd').format(due!),
        'method': mode == 'Partial'
            ? method
            : mode == 'Digital'
            ? 'DIGITAL'
            : 'CASH',
        'tenderedPaisa': tendered,
        'items': [
          for (final l in cart.values)
            {
              'productId': l.product.id,
              'quantity': l.quantity,
              'pricePaisa': l.price,
            },
        ],
      });
      if (!mounted) return;
      refreshStock(ref);
      ref.invalidate(productDetailProvider);
      ref.invalidate(bookProvider);
      ref.invalidate(catalogProvider);
      context.pushReplacement('/shop/receipt/${bill.id}');
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = productError(e);
        });
      }
    }
  }

  Future<void> chooseCustomer() async {
    final selected = await showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _CustomerPicker(),
    );
    if (mounted && selected != null) setState(() => customer = selected);
  }

  Future<void> addProduct() async {
    final p = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _ProductPicker(),
    );
    if (!mounted || p == null) return;
    setState(() {
      if (cart.containsKey(p.id)) {
        change(cart[p.id]!, 1);
      } else if (cart.length < 100) {
        cart[p.id] = CartLine(p);
      } else {
        error = 'Maximum 100 items per sale';
      }
    });
  }

  void change(CartLine l, int step) {
    final next = (((l.quantity ?? 0) * 1000).round() + step * 1000) / 1000;
    if (next > 0 && next <= l.product.stock) {
      l.quantity = next;
      l.quantityVersion++;
      error = '';
    } else if (next > l.product.stock) {
      error = 'Only ${l.product.amount(l.product.stock)} available';
    }
  }

  Widget line(CartLine l) {
    final p = l.product;
    return Card(
      key: ValueKey(p.id),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.displayName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    cart.remove(p.id);
                    error = '';
                  }),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => change(l, -1)),
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: TextFormField(
                    key: ValueKey(l.quantityVersion),
                    initialValue: quantityText(l.quantity ?? 0),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: p.label),
                    onChanged: (s) => setState(() {
                      l.quantity = quantityInput(s, p.unit);
                      error = '';
                    }),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => change(l, 1)),
                  icon: const Icon(Icons.add),
                ),
                Expanded(
                  child: TextFormField(
                    initialValue: l.price == null
                        ? ''
                        : paisaToRupees(l.price!),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Price (Rs.)'),
                    onChanged: (s) => setState(() {
                      l.price = rupeesToPaisa(s);
                      error = '';
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Available ${p.amount(p.stock)} · ${l.valid ? formatMoney(l.total) : "Check quantity or price"}',
              style: TextStyle(color: l.valid ? tealDark : lateRed),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: Text(widget.credit ? 'New credit' : 'New sale')),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(
                  customer?.fullName ??
                      (credit ? 'Select customer' : 'Walk-in'),
                ),
                subtitle: Text(customer?.phone ?? 'Choose existing customer'),
                onTap: chooseCustomer,
                trailing: customer == null
                    ? const Icon(Icons.expand_more)
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => customer = null),
                      ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final created = await context.push<Customer>(
                    '/shop/customers/new',
                    extra: 'checkout',
                  );
                  if (mounted && created != null) {
                    setState(() => customer = created);
                  }
                },
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Add customer'),
              ),
              for (final l in cart.values) line(l),
              OutlinedButton.icon(
                onPressed: addProduct,
                icon: const Icon(Icons.add),
                label: const Text('Add product'),
              ),
              const Divider(height: 32),
              Text(
                validLines
                    ? 'Total  ${formatMoney(total)}'
                    : 'Check cart items',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [
                  for (final m in [
                    if (!widget.credit) ...['Cash', 'Digital'],
                    'Credit',
                    'Partial',
                  ])
                    ChoiceChip(
                      label: Text(m),
                      selected: mode == m,
                      onSelected: (_) => setState(() {
                        if (m == mode) return;
                        mode = m;
                        paid = '';
                        error = '';
                      }),
                    ),
                ],
              ),
              if (mode == 'Partial')
                Wrap(
                  spacing: 8,
                  children: [
                    for (final m in ['CASH', 'DIGITAL'])
                      ChoiceChip(
                        label: Text(m),
                        selected: m == method,
                        onSelected: (_) => setState(() => method = m),
                      ),
                  ],
                ),
              if (mode == 'Cash' || mode == 'Partial')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: TextFormField(
                    key: ValueKey(mode),
                    initialValue: paid,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: mode == 'Cash'
                          ? 'Cash received (Rs.)'
                          : 'Paid now (Rs.)',
                      hintText: ready && mode == 'Cash'
                          ? paisaToRupees(total)
                          : null,
                      helperText: mode == 'Cash'
                          ? 'Leave blank for exact cash'
                          : null,
                    ),
                    onChanged: (s) => setState(() {
                      paid = s.trim();
                      error = '';
                    }),
                  ),
                ),
              if (ready && mode == 'Cash' && (tendered ?? 0) > total)
                Text('Change  ${formatMoney(tendered! - total)}'),
              if (credit) ...[
                if (validLines)
                  Text(
                    'Outstanding  ${formatMoney((total - (tendered ?? 0)).clamp(0, total))}',
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(
                    due == null
                        ? 'Choose due date'
                        : DateFormat.yMMMd().format(due!),
                  ),
                  onTap: () async {
                    final now = nepalTime(DateTime.now());
                    final d = await showDatePicker(
                      context: context,
                      initialDate: due ?? now,
                      firstDate: DateTime(now.year - 10),
                      lastDate: DateTime(now.year + 20),
                    );
                    if (mounted && d != null) setState(() => due = d);
                  },
                ),
              ],
              if (error.isNotEmpty)
                Text(error, style: const TextStyle(color: lateRed)),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: busy || !ready ? null : save,
                child: Text(
                  busy
                      ? 'Saving…'
                      : widget.credit
                      ? 'Record credit'
                      : 'Complete sale',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CustomerPicker extends ConsumerStatefulWidget {
  const _CustomerPicker();
  @override
  ConsumerState<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends ConsumerState<_CustomerPicker> {
  String search = '';
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final provider = customerListProvider((
      search: search,
      status: 'ACTIVE',
      page: page,
    ));
    return Scaffold(
      appBar: AppBar(title: const Text('Choose customer')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(hintText: 'Name or phone'),
              onChanged: (v) => setState(() {
                page = 1;
                search = v.trim();
              }),
            ),
          ),
          Expanded(
            child: ref
                .watch(provider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => TextButton(
                    onPressed: () => ref.invalidate(provider),
                    child: Text(productError(e)),
                  ),
                  data: (data) => ListView(
                    children: [
                      if (data.items.isEmpty)
                        const Center(child: Text('No customers found')),
                      for (final c in data.items)
                        ListTile(
                          title: Text(c.fullName),
                          subtitle: Text(c.phone),
                          onTap: () => Navigator.pop(context, c),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (page > 1)
                            TextButton(
                              onPressed: () => setState(() => page--),
                              child: const Text('Previous'),
                            ),
                          if (page * 20 < data.total)
                            TextButton(
                              onPressed: () => setState(() => page++),
                              child: const Text('Next'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

class _ProductPicker extends ConsumerStatefulWidget {
  const _ProductPicker();
  @override
  ConsumerState<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends ConsumerState<_ProductPicker> {
  String term = '', category = '', brand = '';
  Widget filter(
    String label,
    String current,
    Iterable<String?> values,
    ValueChanged<String> update,
  ) => Expanded(
    child: DropdownButtonFormField<String>(
      initialValue: current,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem(value: '', child: Text('All')),
        for (final v in values.whereType<String>().toSet().toList()..sort())
          DropdownMenuItem(
            value: v,
            child: Text(v, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() => update(v!)),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Available products')),
    body: ref
        .watch(catalogProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => TextButton(
            onPressed: () => ref.invalidate(catalogProvider),
            child: Text(productError(e)),
          ),
          data: (products) {
            final rows = products
                .where(
                  (p) =>
                      (category.isEmpty || p.category == category) &&
                      (brand.isEmpty || p.brand?.name == brand) &&
                      '${p.displayName} ${p.sku ?? ""}'.toLowerCase().contains(
                        term,
                      ),
                )
                .toList();
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 12,
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Product or SKU',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (s) =>
                        setState(() => term = s.trim().toLowerCase()),
                  ),
                  Row(
                    spacing: 10,
                    children: [
                      filter(
                        'Category',
                        category,
                        products.map((p) => p.category),
                        (v) => category = v,
                      ),
                      filter(
                        'Brand',
                        brand,
                        products.map((p) => p.brand?.name),
                        (v) => brand = v,
                      ),
                    ],
                  ),
                  if (rows.isEmpty) const Text('No available products'),
                  Expanded(
                    child: ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (_, i) {
                        final p = rows[i];
                        return ListTile(
                          title: Text(p.displayName),
                          subtitle: Text('${p.amount(p.stock)} available'),
                          trailing: Text(formatMoney(p.price)),
                          onTap: () => Navigator.pop(context, p),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
  );
}
