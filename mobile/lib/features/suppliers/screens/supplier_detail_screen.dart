import '../../purchases/screens/purchases_screen.dart';

import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/supplier.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/supplier_list_provider.dart';
import '../providers/supplier_detail_provider.dart';
import '../data/supplier_repository.dart';

import '../../../core/utils/money_format.dart';
import '../../products/models/product.dart';
import '../widgets/supplier_row.dart';
import '../widgets/link_product_sheet.dart';
import 'supplier_form_screen.dart';

class SupplierDetailScreen extends ConsumerWidget {
  const SupplierDetailScreen(this.id, {super.key});
  final String id;
  Future<void> action(BuildContext context, WidgetRef ref, String key) async {
    if (key == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete supplier?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    try {
      await ref.read(supplierRepositoryProvider).action(id, key);
      if (!context.mounted) return;
      refreshSuppliers(ref, deleted: key == 'delete');
      if (key == 'delete') Navigator.pop(context);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(supplierError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(supplierDetailProvider(id));
    final s = result.value;
    return Scaffold(
      backgroundColor: mint,
      appBar: AppBar(
        title: const Text('Supplier'),
        actions: [
          if (s != null) ...[
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SupplierFormScreen(supplier: s),
                ),
              ),
              child: const Text('Edit'),
            ),
            PopupMenuButton<String>(
              onSelected: (k) => action(context, ref, k),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: s.active ? 'deactivate' : 'reactivate',
                  child: Text(s.active ? 'Hide supplier' : 'Show supplier'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete', style: TextStyle(color: lateRed)),
                ),
              ],
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: result.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => TextButton(
            onPressed: () => ref.invalidate(supplierDetailProvider(id)),
            child: Text('${supplierError(e)} Retry'),
          ),
          data: (s) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Text(
                            s.name,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          if (s.contact != null) Text(s.contact!),
                          Text(
                            s.measured == null
                                ? usual(s.days)
                                : 'Usually ${delivery(s.days)} · actually about ${quantityText(s.measured!)} days (last ${s.measuredCount} ${s.measuredCount == 1 ? "delivery" : "deliveries"})',
                            style: const TextStyle(color: tealDark),
                          ),
                          if (!s.active) const Text('Hidden supplier'),
                        ],
                      ),
                    ),
                    CallSupplier(s.phone),
                  ],
                ),
              ),
              for (final e in {
                'Phone': s.phone,
                'Other phone': s.alt,
                'Address': s.address,
                'PAN/VAT': s.pan,
                'Notes': s.notes,
              }.entries)
                if (e.value != null) ...[
                  ListTile(
                    tileColor: white,
                    title: Text(
                      e.key,
                      style: const TextStyle(fontSize: 13, color: muted),
                    ),
                    subtitle: Text(
                      e.value!,
                      style: const TextStyle(fontSize: 16, color: navy),
                    ),
                  ),
                  const Divider(height: 1, color: divider),
                ],
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Products from this supplier',
                      style: TextStyle(
                        color: navy,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showLink(context, supplier: s),
                      icon: const Icon(Icons.add),
                      label: const Text('Link product'),
                    ),
                  ],
                ),
              ),
              for (final p in s.products) ...[
                ListTile(
                  tileColor: white,
                  onTap: () => showLink(context, supplier: s, link: p),
                  title: Text(p.name),
                  subtitle: Text(
                    [
                      p.days == null
                          ? 'Uses usual time'
                          : p.days == 0
                          ? 'Delivers same day'
                          : 'Delivers in ${delivery(p.effective)}',
                      if (p.cost != null) 'Last price: ${formatMoney(p.cost!)}',
                      'Stock: ${quantityText(p.stock!)} ${unitLabel(p.unit!, p.stock!)}',
                    ].join('\n'),
                  ),
                  trailing: p.preferred
                      ? const Text(
                          'Preferred',
                          style: TextStyle(
                            color: tealDark,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      : null,
                ),
                const Divider(height: 1, color: divider),
              ],
              SupplierPurchases(s.id),
            ],
          ),
        ),
      ),
    );
  }
}
