import '../../suppliers/widgets/link_product_sheet.dart';
import '../../suppliers/models/supplier.dart';

import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/product_list_provider.dart';
import '../providers/product_detail_provider.dart';
import '../data/product_repository.dart';

import 'package:intl/intl.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/money_format.dart';
import '../widgets/stock_bar.dart';
import '../widgets/adjust_stock_sheet.dart';
import 'product_form_screen.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen(this.id, {super.key});
  final String id;
  Future<void> action(
    BuildContext context,
    WidgetRef ref,
    Product p,
    String key,
  ) async {
    Future<bool> ask(String title, String button) async =>
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(button),
              ),
            ],
          ),
        ) ??
        false;
    if (key == 'delete' && !await ask('Delete ${p.displayName}?', 'Delete')) {
      return;
    }
    if (!context.mounted) return;
    try {
      await ref.read(productsProvider).action(id, key);
      if (!context.mounted) return;
      refreshStock(ref, id: key == 'delete' ? null : id);
      if (key == 'delete') Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;
      if (key == 'delete' && p.active && e is ApiException && e.status == 409) {
        if (await ask(e.message, 'Hide from sales instead') &&
            context.mounted) {
          await action(context, ref, p, 'deactivate');
        }
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(productError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(productDetailProvider(id));
    final p = result.value;
    return Scaffold(
      backgroundColor: mint,
      appBar: AppBar(
        title: const Text('Product details'),
        actions: [
          if (p != null)
            PopupMenuButton<String>(
              onSelected: (key) => action(context, ref, p, key),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: p.active ? 'deactivate' : 'reactivate',
                  child: Text(p.active ? 'Hide from sales' : 'Show in sales'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Delete product',
                    style: TextStyle(color: lateRed),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: result.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(productDetailProvider(id)),
            child: Text('${productError(e)} Retry'),
          ),
        ),
        data: (p) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text(
                    p.displayName,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  Text(
                    '${p.classification} · ${formatMoney(p.price)} / ${p.label}',
                  ),
                  if (p.brand?.active == false) const Text('Inactive brand'),
                  if (p.sku != null) Text('Code: ${p.sku}'),
                  if (!p.active) const Text('Hidden from sales'),
                  Text(
                    '${p.amount(p.stock)} left',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: stockColor(p),
                    ),
                  ),
                  StockBar(p),
                  Text(
                    '${p.status == "OUT"
                        ? "Out of stock"
                        : p.status == "LOW"
                        ? "Running low"
                        : "In stock"} · Alert at ${p.amount(p.level)}',
                  ),
                  Wrap(
                    spacing: 12,
                    children: [
                      FilledButton(
                        onPressed: () => adjustStock(context, p),
                        child: const Text('Adjust stock'),
                      ),
                      OutlinedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductFormScreen(product: p),
                          ),
                        ),
                        child: const Text('Edit'),
                      ),
                    ],
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Suppliers',
                      style: TextStyle(
                        color: navy,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      p.preferred == null
                          ? 'No preferred supplier'
                          : '${p.preferred!.name} · ${delivery(p.preferred!.effective)}',
                    ),
                    trailing: TextButton(
                      onPressed: () => showLink(context, product: p),
                      child: const Text('Change'),
                    ),
                  ),
                  const Text(
                    'Stock history',
                    style: TextStyle(
                      fontSize: 19,
                      color: navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            for (final m in p.movements) ...[
              ListTile(
                tileColor: white,
                title: Text(m.description),
                subtitle: Text(
                  [
                    DateFormat('d MMM yyyy, h:mm a').format(m.date),
                    if (m.snapshotName == null)
                      'Earlier entry · current product details'
                    else if (m.snapshotName != p.displayName)
                      'Recorded as: ${m.snapshotName}',
                    'Balance: ${quantityText(m.balance)} ${unitLabel(m.snapshotUnit ?? p.unit, m.balance)}',
                    if (m.note != null) m.note!,
                  ].join('\n'),
                ),
                trailing: Text(
                  '${m.change > 0 ? "+" : ""}${quantityText(m.change)}',
                  style: TextStyle(
                    color: m.change < 0 ? lateRed : greenText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Divider(height: 1, color: divider),
            ],
          ],
        ),
      ),
    );
  }
}
