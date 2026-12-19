import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/purchase.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money_format.dart';
import '../providers/purchase_list_provider.dart';
import '../providers/purchase_detail_provider.dart';
import '../data/purchase_repository.dart';

import '../widgets/add_item_sheet.dart';
import '../widgets/purchase_item_row.dart';
import '../providers/purchase_draft_provider.dart';
import '../../suppliers/models/supplier.dart';
import '../../suppliers/providers/supplier_detail_provider.dart';
import 'purchase_detail_screen.dart';

class NewPurchaseScreen extends ConsumerStatefulWidget {
  const NewPurchaseScreen({super.key, this.purchase});
  final Purchase? purchase;
  @override
  ConsumerState<NewPurchaseScreen> createState() => _NewState();
}

class _NewState extends ConsumerState<NewPurchaseScreen> {
  Purchase? get old => widget.purchase;
  late String? supplierId = old?.supplierId;
  late String bill = old?.bill ?? '', note = old?.note ?? '';
  String? error;
  bool busy = false;
  void changed() => setState(() => error = null);
  Future<void> save(PurchaseDraft draft, bool order) async {
    final issue = draft.validate();
    if (issue != null || supplierId == null) {
      setState(() => error = issue ?? 'Choose a supplier');
      return;
    }
    setState(() => busy = true);
    try {
      final repo = ref.read(purchaseRepositoryProvider);
      final saved = await repo.save({
        'supplierId': supplierId,
        'supplierBillNo': bill.trim(),
        'note': note.trim(),
        'items': [for (final l in draft.lines) l.json(false)],
        if (old == null) 'markAsOrdered': order,
      }, old?.id);
      if (order && saved.status == 'DRAFT') {
        if (mounted) refreshPurchases(ref, id: saved.id);
        await repo.action(saved.id, 'order');
      }
      if (!mounted) return;
      refreshPurchases(ref, id: old?.id);
      if (old != null) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => PurchaseDetailScreen(saved.id)),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = purchaseError(e);
        });
      }
    }
  }

  Future<void> add(Supplier s, PurchaseDraft draft) async {
    final line = await showModalBottomSheet<DraftLine>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AddItemSheet(supplier: s),
    );
    if (!mounted || line == null) return;
    if (draft.lines.any((l) => l.productId == line.productId)) {
      setState(() => error = 'Each product can only appear once');
      return;
    }
    draft.lines.add(line);
    changed();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(purchaseDraftProvider(old));
    final supplier = supplierId == null
        ? null
        : ref.watch(supplierDetailProvider(supplierId!));
    final s = supplier?.value;
    final days = s == null
        ? 0
        : draft.lines.isEmpty
        ? s.days
        : draft.lines
              .map(
                (l) =>
                    s.products
                        .where((p) => p.productId == l.productId)
                        .firstOrNull
                        ?.effective ??
                    s.days,
              )
              .reduce((a, b) => a > b ? a : b);
    final ordered = old?.status == 'ORDERED';
    return Scaffold(
      backgroundColor: mint,
      appBar: AppBar(
        title: Text(old == null ? 'New purchase' : 'Edit purchase'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    ListTile(
                      tileColor: white,
                      title: Text(s?.name ?? 'Choose supplier'),
                      subtitle: s == null ? null : Text(usual(s.days)),
                      trailing: const Icon(Icons.expand_more),
                      onTap: () async {
                        final next = await chooseSupplier(context);
                        if (mounted && next != null) {
                          supplierId = next.id;
                          changed();
                        }
                      },
                    ),
                    if (supplier?.hasError == true)
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(supplierDetailProvider(supplierId!)),
                        child: const Text('Retry supplier'),
                      ),
                    if (s != null)
                      Text(
                        'Expected by ${shortDate((old?.ordered ?? DateTime.now()).add(Duration(days: days)))}',
                        style: const TextStyle(color: tealDark),
                      ),
                    for (final l in draft.lines)
                      PurchaseItemRow(
                        l,
                        changed,
                        key: ObjectKey(l),
                        remove: () {
                          draft.lines.remove(l);
                          changed();
                        },
                      ),
                    TextButton.icon(
                      onPressed: s == null ? null : () => add(s, draft),
                      icon: const Icon(Icons.add),
                      label: const Text('Add item'),
                    ),
                    TextFormField(
                      initialValue: bill,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Bill number (optional)',
                        counterText: '',
                      ),
                      onChanged: (v) => bill = v,
                    ),
                    TextFormField(
                      initialValue: note,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        counterText: '',
                      ),
                      onChanged: (v) => note = v,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                spacing: 8,
                children: [
                  if (error != null)
                    Text(error!, style: const TextStyle(color: lateRed)),
                  Text(
                    'Total ${formatMoney(draft.total)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: busy ? null : () => save(draft, false),
                        child: Text(ordered ? 'Save changes' : 'Save draft'),
                      ),
                      if (!ordered)
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: teal),
                          onPressed: busy ? null : () => save(draft, true),
                          child: const Text('Mark as ordered'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
