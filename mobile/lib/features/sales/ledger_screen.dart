import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money_format.dart';
import '../products/data/product_repository.dart';
import '../products/models/product.dart';
import '../shopkeeper/providers/dashboard_provider.dart';
import 'sales.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key, required this.credit, this.customerId});
  final bool credit;
  final String? customerId;
  @override
  ConsumerState<LedgerScreen> createState() => _LedgerState();
}

class _LedgerState extends ConsumerState<LedgerScreen> {
  String term = '', filter = 'All';
  @override
  Widget build(BuildContext context) {
    final credit = widget.credit, individual = widget.customerId != null;
    final today = shopDay(nepalTime(DateTime.now()));
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (!credit)
            TextButton.icon(
              onPressed: () => context.push('/shop/performance'),
              icon: const Icon(Icons.bar_chart),
              label: const Text('Performance'),
            ),
        ],
        title: Text(
          individual
              ? 'Customer ledger'
              : credit
              ? 'Udhaar'
              : 'Sales',
        ),
      ),
      body: ref
          .watch(bookProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(bookProvider),
                child: Text('${productError(e)}\nTry again'),
              ),
            ),
            data: (book) {
              final rows = book.bills
                  .where(
                    (b) =>
                        (!credit || b.due != null) &&
                        (!individual || b.customer?.id == widget.customerId),
                  )
                  .toList();
              final visible = rows
                  .where(
                    (b) =>
                        (filter == 'All' || b.status(today) == filter) &&
                        '${b.name} ${b.customer?.phone ?? ''} ${b.id}'
                            .toLowerCase()
                            .contains(term),
                  )
                  .toList();
              final groups = visible.byCustomer;
              final grouped = credit && !individual;
              final count = grouped ? groups.length : visible.length;
              final ledgers = rows.byCustomer;
              final ids = groups.keys.toList();
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(dashboardProvider);
                  ref.invalidate(bookProvider);
                  try {
                    await ref.read(bookProvider.future);
                  } catch (_) {
                    // The provider renders the retry action.
                  }
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: count + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          if (individual && rows.isNotEmpty)
                            Text(
                              '${rows.first.name} · ${rows.first.customer!.phone}',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          if (credit)
                            Card(
                              color: paper,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Outstanding'),
                                    Text(
                                      formatMoney(rows.outstanding),
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                    ),
                                    Text(
                                      'Overdue  ${formatMoney(rows.where((b) => b.status(today) == "Overdue").outstanding)}',
                                      style: const TextStyle(color: lateRed),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (!individual)
                            FilledButton.icon(
                              onPressed: () => context.push(
                                credit ? '/shop/credit' : '/shop/checkout',
                              ),
                              icon: const Icon(Icons.add),
                              label: Text(credit ? 'New credit' : 'New sale'),
                            ),
                          if (!individual)
                            TextField(
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.search),
                                hintText: credit
                                    ? 'Name or phone'
                                    : 'Customer or receipt number',
                              ),
                              onChanged: (s) =>
                                  setState(() => term = s.trim().toLowerCase()),
                            ),
                          if (credit)
                            Wrap(
                              spacing: 6,
                              children: [
                                for (final f in [
                                  'All',
                                  'Overdue',
                                  'Upcoming',
                                  'Settled',
                                ])
                                  ChoiceChip(
                                    label: Text(f),
                                    selected: f == filter,
                                    onSelected: (_) =>
                                        setState(() => filter = f),
                                  ),
                              ],
                            ),
                          if (count == 0)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(
                                child: Text('No matching transactions'),
                              ),
                            ),
                        ],
                      );
                    }
                    if (grouped) {
                      final id = ids[index - 1],
                          ledger = ledgers[id]!,
                          customer = ledger.first.customer!;
                      final late = ledger
                          .where((b) => b.status(today) == 'Overdue')
                          .outstanding;
                      return Card(
                        child: ListTile(
                          title: Text(customer.fullName),
                          subtitle: Text(
                            '${customer.phone}\n${late > 0
                                ? "Overdue ${formatMoney(late)}"
                                : ledger.outstanding == 0
                                ? "Settled"
                                : "Upcoming"}',
                          ),
                          trailing: Text(formatMoney(ledger.outstanding)),
                          onTap: () => context.push('/shop/ledger/$id'),
                        ),
                      );
                    }
                    final b = visible[index - 1];
                    return Card(
                      child: ListTile(
                        title: Text(
                          credit ? 'Bill · ${formatMoney(b.total)}' : b.name,
                        ),
                        subtitle: Text(
                          '${stamp(b.time)}\n${credit ? "${b.status(today)} · Due ${DateFormat.yMMMd().format(b.due!)}" : b.paymentLabel}',
                        ),
                        trailing: Text(
                          formatMoney(credit ? b.balance : b.total),
                        ),
                        onTap: () => context.push('/shop/receipt/${b.id}'),
                      ),
                    );
                  },
                ),
              );
            },
          ),
    );
  }
}

class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Sales receipt')),
    body: ref
        .watch(bookProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(bookProvider),
              child: const Text('Reload receipt'),
            ),
          ),
          data: (book) {
            final b = book.bills.where((s) => s.id == id).firstOrNull;
            if (b == null) return const Center(child: Text('Sale unavailable'));
            Widget amount(String title, int value) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(title),
              trailing: Text(
                formatMoney(value),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            );
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  book.shop,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SelectableText('#${b.id}'),
                Text(stamp(b.time)),
                Text('${b.name} · ${b.paymentLabel}'),
                const Divider(),
                for (final i in b.items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(i.name),
                    subtitle: Text(
                      '${quantityText(i.quantity)} ${unitLabel(i.unit, i.quantity)} × ${formatMoney(i.price)}',
                    ),
                    trailing: Text(formatMoney(i.total)),
                  ),
                const Divider(),
                amount('Total', b.total),
                amount('Outstanding', b.balance),
                if (b.due != null)
                  Text(
                    '${b.status(shopDay(nepalTime(DateTime.now())))} · Due ${DateFormat.yMMMd().format(b.due!)}',
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Payment history',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                if (b.payments.isEmpty) const Text('No payments yet'),
                for (final p in b.payments) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${p.initial ? "At sale" : "Repayment"} · ${p.method}',
                    ),
                    subtitle: Text(stamp(p.time)),
                    trailing: Text(formatMoney(p.amount)),
                  ),
                  if (p.tendered > p.amount) ...[
                    amount('Cash received', p.tendered),
                    amount('Change', p.tendered - p.amount),
                  ],
                ],
                if (b.balance > 0)
                  FilledButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => _Repay(b),
                    ),
                    child: const Text('Record repayment'),
                  ),
              ],
            );
          },
        ),
  );
}

class _Repay extends ConsumerStatefulWidget {
  const _Repay(this.bill);
  final Bill bill;
  @override
  ConsumerState<_Repay> createState() => _RepayState();
}

class _RepayState extends ConsumerState<_Repay> {
  final key = requestKey();
  late int? amount = widget.bill.balance;
  String method = 'CASH', error = '';
  bool busy = false;
  Future<void> save() async {
    if (busy) return;
    if (amount == null || amount! <= 0 || amount! > widget.bill.balance) {
      setState(() => error = 'Enter an amount up to the balance');
      return;
    }
    setState(() => busy = true);
    try {
      await ref.read(salesRepositoryProvider).save({
        'requestId': key,
        'method': method,
        'amountPaisa': amount,
      }, saleId: widget.bill.id);
      if (!mounted) return;
      ref.invalidate(bookProvider);
      ref.invalidate(dashboardProvider);
      Navigator.pop(context);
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
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: const Text('Record repayment'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Outstanding ${formatMoney(widget.bill.balance)}'),
          TextFormField(
            enabled: !busy,
            initialValue: paisaToRupees(widget.bill.balance),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount (Rs.)'),
            onChanged: (s) => amount = rupeesToPaisa(s),
          ),
          Wrap(
            children: [
              for (final m in ['CASH', 'DIGITAL'])
                ChoiceChip(
                  label: Text(m),
                  selected: method == m,
                  onSelected: busy ? null : (_) => setState(() => method = m),
                ),
            ],
          ),
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: lateRed)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: const Text('Save payment'),
        ),
      ],
    ),
  );
}
