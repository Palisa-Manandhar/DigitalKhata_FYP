import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/purchase.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money_format.dart';
import '../providers/purchase_list_provider.dart';
import '../providers/purchase_detail_provider.dart';
import '../data/purchase_repository.dart';

import '../../products/models/product.dart';
import 'new_purchase_screen.dart';
import 'receive_purchase_screen.dart';

void openPurchase(BuildContext context, String id) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute(builder: (_) => PurchaseDetailScreen(id)));

class PurchaseDetailScreen extends ConsumerStatefulWidget {
  const PurchaseDetailScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<PurchaseDetailScreen> createState() => _DetailState();
}

class _DetailState extends ConsumerState<PurchaseDetailScreen> {
  bool busy = false;
  Future<void> act(String key, String title) async {
    if (key != 'order') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('$title?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Go back'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(title),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    setState(() => busy = true);
    try {
      await ref.read(purchaseRepositoryProvider).action(widget.id, key);
      if (!mounted) return;
      refreshPurchases(ref, id: key == 'delete' ? null : widget.id);
      if (key == 'delete') Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(purchaseError(e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void open(Widget w) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => w));
  @override
  Widget build(BuildContext context) {
    final provider = purchaseDetailProvider(widget.id);
    return Scaffold(
      backgroundColor: mint,
      appBar: AppBar(title: const Text('Purchase details')),
      body: SafeArea(
        child: ref
            .watch(provider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text('${purchaseError(e)} Retry'),
              ),
              data: (p) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    p.supplier,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  Text(
                    '${p.number} · ${p.status.toLowerCase()}',
                    style: const TextStyle(
                      color: tealDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final entry in {
                    'Created': p.created,
                    'Ordered': p.ordered,
                    'Expected': p.expected,
                    'Received': p.received,
                  }.entries)
                    if (entry.value != null)
                      Text('${entry.key} ${shortDate(entry.value!)}'),
                  if (p.bill?.isNotEmpty == true) Text('Bill ${p.bill}'),
                  if (p.note?.isNotEmpty == true) Text(p.note!),
                  const SizedBox(height: 18),
                  for (final item in p.items) ...[
                    ListTile(
                      tileColor: white,
                      title: Text(item.name),
                      subtitle: Text(
                        '${quantityText(item.received ?? item.ordered)} ${unitLabel(item.unit, item.received ?? item.ordered)} × ${formatMoney(item.cost)}${item.received != null ? ' · ordered ${quantityText(item.ordered)}' : ''}',
                      ),
                      trailing: Text(formatMoney(item.total)),
                    ),
                    const Divider(height: 1, color: divider),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'Total ${formatMoney(p.total)}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ),
                  if (p.editable)
                    AbsorbPointer(
                      absorbing: busy,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            onPressed: () => open(ReceivePurchaseScreen(p)),
                            child: const Text('Stock arrived'),
                          ),
                          if (p.status == 'DRAFT')
                            OutlinedButton(
                              onPressed: () => act('order', 'Mark as ordered'),
                              child: const Text('Mark as ordered'),
                            ),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    open(NewPurchaseScreen(purchase: p)),
                                child: const Text('Edit'),
                              ),
                              TextButton(
                                onPressed: () =>
                                    act('cancel', 'Cancel purchase'),
                                child: const Text('Cancel purchase'),
                              ),
                              if (p.status == 'DRAFT')
                                TextButton(
                                  onPressed: () =>
                                      act('delete', 'Delete draft'),
                                  child: const Text(
                                    'Delete draft',
                                    style: TextStyle(color: lateRed),
                                  ),
                                ),
                            ],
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
