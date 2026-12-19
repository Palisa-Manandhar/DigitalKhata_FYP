import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../data/inventory_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../products/models/product.dart';
import '../../products/providers/product_detail_provider.dart';
import '../../suppliers/widgets/link_product_sheet.dart';
import '../../suppliers/models/supplier.dart';
import '../../purchases/providers/purchase_list_provider.dart';
import '../../purchases/providers/purchase_detail_provider.dart';
import '../../purchases/screens/purchase_detail_screen.dart';
import '../../purchases/widgets/purchase_row.dart';
import '../../purchases/data/purchase_repository.dart';
import '../providers/inventory_provider.dart';

Future<bool> makeDrafts(
  BuildContext context,
  WidgetRef ref,
  List<String> ids,
) async {
  try {
    final result = await ref.read(purchaseRepositoryProvider).fromLow(ids);
    if (!context.mounted) return false;
    refreshPurchases(ref);
    if (result.missing.isNotEmpty || result.drafts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.missing.isEmpty
                ? 'No more stock is needed.'
                : 'Choose a supplier for ${result.missing.join(", ")}',
          ),
        ),
      );
    }
    if (result.drafts.length == 1) {
      openPurchase(context, result.drafts.first.id);
    }
    if (result.drafts.length > 1) {
      await showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('Created drafts')),
              for (final p in result.drafts)
                PurchaseRow(p, () => openPurchase(ctx, p.id)),
            ],
          ),
        ),
      );
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(purchaseError(e))));
    }
    return false;
  }
}

Future<void> choosePreferred(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  try {
    final p = await ref.read(productDetailProvider(id).future);
    if (context.mounted) await showLink(context, product: p);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(purchaseError(e))));
    }
  }
}

class LowStockScreen extends ConsumerStatefulWidget {
  const LowStockScreen({super.key});
  @override
  ConsumerState<LowStockScreen> createState() => _LowState();
}

class _LowState extends ConsumerState<LowStockScreen> {
  final selected = <String>{};
  bool busy = false;
  @override
  Widget build(BuildContext context) => ref
      .watch(lowStockProvider)
      .when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => TextButton(
          onPressed: () => ref.invalidate(lowStockProvider),
          child: Text('${purchaseError(e)} Retry'),
        ),
        data: (List<LowGroup> groups) {
          final ids = [
            for (final g in groups)
              for (final i in g.items)
                if (selected.contains(i.id) &&
                    i.suggested > 0 &&
                    g.supplier != null)
                  i.id,
          ];
          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(lowStockProvider);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (groups.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Nothing is running low. Stock looks fine.',
                          ),
                        ),
                      for (final g in groups) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                          child: Text(
                            g.supplier == null
                                ? 'No supplier yet'
                                : '${g.supplier} · ${g.days == 0 ? "delivers same day" : "delivers in ${delivery(g.days!)}"}',
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        for (final p in g.items) ...[
                          Material(
                            color: white,
                            child: Row(
                              children: [
                                Checkbox(
                                  value: ids.contains(p.id),
                                  onChanged:
                                      g.supplier == null ||
                                          p.suggested == 0 ||
                                          busy
                                      ? null
                                      : (v) => setState(() {
                                          if (v == true) {
                                            selected.add(p.id);
                                          } else {
                                            selected.remove(p.id);
                                          }
                                        }),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.name,
                                          style: const TextStyle(
                                            color: navy,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          p.stock == 0
                                              ? 'None left'
                                              : '${quantityText(p.stock)} ${unitLabel(p.unit, p.stock)} left',
                                          style: TextStyle(
                                            color: p.stock == 0
                                                ? lateRed
                                                : lowAmber,
                                          ),
                                        ),
                                        if (p.onOrder > 0)
                                          Text(
                                            '${quantityText(p.onOrder)} on order',
                                          ),
                                        if (p.days != g.days && p.days != null)
                                          Text(delivery(p.days!)),
                                        if (g.supplier == null)
                                          TextButton(
                                            onPressed: () => choosePreferred(
                                              context,
                                              ref,
                                              p.id,
                                            ),
                                            child: const Text(
                                              'Choose supplier',
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 16),
                                    child: Text(
                                      'Suggested ${quantityText(p.suggested)} ${unitLabel(p.unit, p.suggested)}',
                                      style: const TextStyle(color: tealDark),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, color: divider),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              if (groups.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    onPressed: busy || ids.isEmpty
                        ? null
                        : () async {
                            setState(() => busy = true);
                            final ok = await makeDrafts(context, ref, ids);
                            if (mounted) {
                              setState(() {
                                busy = false;
                                if (ok) selected.clear();
                              });
                            }
                          },
                    child: Text('Make purchase list (${ids.length})'),
                  ),
                ),
            ],
          );
        },
      );
}
