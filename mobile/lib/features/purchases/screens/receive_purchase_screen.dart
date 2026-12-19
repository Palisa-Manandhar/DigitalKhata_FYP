import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/purchase.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money_format.dart';
import '../providers/purchase_list_provider.dart';
import '../providers/purchase_detail_provider.dart';
import '../data/purchase_repository.dart';

import '../providers/purchase_draft_provider.dart';
import '../widgets/purchase_item_row.dart';

class ReceivePurchaseScreen extends ConsumerStatefulWidget {
  const ReceivePurchaseScreen(this.purchase, {super.key});
  final Purchase purchase;
  @override
  ConsumerState<ReceivePurchaseScreen> createState() => _ReceiveState();
}

class _ReceiveState extends ConsumerState<ReceivePurchaseScreen> {
  late final draft = PurchaseDraft(widget.purchase);
  late String bill = widget.purchase.bill ?? '';
  String? error;
  bool busy = false;
  Future<void> submit() async {
    final issue = draft.validate(receive: true);
    if (issue != null) {
      setState(() => error = issue);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm delivery?'),
        content: Text(
          'Receive ${draft.lines.length} item(s) for ${formatMoney(draft.total)}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    setState(() => busy = true);
    try {
      await ref
          .read(purchaseRepositoryProvider)
          .action(
            widget.purchase.id,
            'receive',
            body: {
              'items': [for (final l in draft.lines) l.json(true)],
              'supplierBillNo': bill.trim(),
            },
          );
      if (!mounted) return;
      refreshPurchases(ref, id: widget.purchase.id);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Stock updated')));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = purchaseError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      backgroundColor: mint,
      appBar: AppBar(title: const Text('Receive purchase')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    Text(
                      '${widget.purchase.supplier} · ${widget.purchase.number}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    const Text(
                      'Stock will increase by these amounts. This cannot be undone.',
                      style: TextStyle(color: lowAmber),
                    ),
                    for (final l in draft.lines)
                      PurchaseItemRow(
                        l,
                        () => setState(() => error = null),
                        receiving: true,
                      ),
                    TextFormField(
                      initialValue: bill,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Bill number (optional)',
                      ),
                      onChanged: (v) => bill = v,
                    ),
                  ],
                ),
              ),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: lateRed)),
            Padding(
              padding: const EdgeInsets.all(14),
              child: FilledButton(
                onPressed: busy ? null : submit,
                child: Text('Receive stock · ${formatMoney(draft.total)}'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
