import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/product.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/product_list_provider.dart';
import '../providers/product_detail_provider.dart';
import '../data/product_repository.dart';

Future<void> adjustStock(BuildContext context, Product p) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AdjustStockSheet(p),
    );

class AdjustStockSheet extends ConsumerStatefulWidget {
  const AdjustStockSheet(this.product, {super.key});
  final Product product;
  @override
  ConsumerState<AdjustStockSheet> createState() => _AdjustState();
}

class _AdjustState extends ConsumerState<AdjustStockSheet> {
  final amount = TextEditingController(text: '1'),
      note = TextEditingController();
  bool add = true, busy = false;
  String reason = 'COUNT_CORRECTION';
  String? error;
  Product get p => widget.product;
  num? get quantity => quantityInput(amount.text, p.unit);
  num get balance =>
      ((p.stock * 1000).round() +
          (add ? 1 : -1) * ((quantity ?? 0) * 1000).round()) /
      1000;
  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  void step(int delta) => setState(() {
    amount.text = quantityText(
      ((quantity ?? 0) + delta).clamp(0, 999999999.999),
    );
    error = null;
  });
  Future<void> confirm() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(productsProvider).adjust(p.id, {
        'type': add ? 'ADD' : 'REMOVE',
        'quantity': quantity,
        'reason': reason,
        if (note.text.trim().isNotEmpty) 'note': note.text.trim(),
      });
      if (mounted) {
        refreshStock(ref, id: p.id);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = productError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid =
        (quantity ?? 0) > 0 && balance >= 0 && balance <= 999999999.999;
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
            spacing: 16,
            children: [
              Text(
                p.displayName,
                style: const TextStyle(
                  color: navy,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: true, label: Text('Add stock')),
                  ButtonSegment(value: false, label: Text('Remove stock')),
                ],
                selected: {add},
                onSelectionChanged: (v) => setState(() {
                  add = v.first;
                  error = null;
                }),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () => step(-1),
                    icon: const Icon(Icons.remove),
                  ),
                  Expanded(
                    child: TextField(
                      controller: amount,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: fractional(p.unit),
                      ),
                      decoration: InputDecoration(
                        labelText: 'Quantity (${p.label})',
                      ),
                      onChanged: (_) => setState(() => error = null),
                    ),
                  ),
                  IconButton(
                    onPressed: () => step(1),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              DropdownButtonFormField<String>(
                initialValue: reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                items: [
                  for (final e in const {
                    'COUNT_CORRECTION': 'Count correction',
                    'DAMAGED': 'Damaged',
                    'EXPIRED': 'Expired',
                    'OTHER': 'Other',
                  }.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => reason = v!),
              ),
              TextField(
                controller: note,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              Text(
                error ??
                    (valid
                        ? 'New stock will be: ${p.amount(balance)}'
                        : balance < 0
                        ? 'Only ${quantityText(p.stock)} left'
                        : fractional(p.unit)
                        ? 'Enter a positive quantity with up to 3 decimals'
                        : 'Enter a positive whole number'),
                style: TextStyle(
                  color: valid && error == null ? tealDark : lateRed,
                ),
              ),
              FilledButton(
                onPressed: busy || !valid ? null : confirm,
                child: const Text('Confirm'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
