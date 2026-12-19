import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import '../models/purchase.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/purchase_list_provider.dart';
import '../data/purchase_repository.dart';
import '../widgets/purchase_row.dart';
import '../widgets/add_item_sheet.dart';
import 'new_purchase_screen.dart';
import 'purchase_detail_screen.dart';

class PurchasesScreen extends ConsumerStatefulWidget {
  const PurchasesScreen({super.key, this.initialStatus = ''});
  final String initialStatus;
  @override
  ConsumerState<PurchasesScreen> createState() => _ListState();
}

class _ListState extends ConsumerState<PurchasesScreen> {
  late String status = widget.initialStatus;
  String supplier = '', name = '';
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final provider = purchaseListProvider((
      status: status,
      supplier: supplier,
      page: page,
    ));
    final result = ref.watch(provider);
    return Scaffold(
      backgroundColor: mint,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'purchase',
        backgroundColor: teal,
        foregroundColor: white,
        onPressed: () => Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute(builder: (_) => const NewPurchaseScreen())),
        icon: const Icon(Icons.add),
        label: const Text('New purchase'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    value: status,
                    isExpanded: true,
                    items: [
                      for (final e in const {
                        '': 'All statuses',
                        'DRAFT': 'Draft',
                        'ORDERED': 'Ordered',
                        'RECEIVED': 'Received',
                        'CANCELLED': 'Cancelled',
                      }.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => setState(() {
                      status = v!;
                      page = 1;
                    }),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      final s = await chooseSupplier(context, all: true);
                      if (mounted && s != null) {
                        setState(() {
                          supplier = s.id;
                          name = s.name;
                          page = 1;
                        });
                      }
                    },
                    child: Text(
                      name.isEmpty ? 'All suppliers' : name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (supplier != '')
                  IconButton(
                    onPressed: () => setState(() {
                      supplier = '';
                      name = '';
                      page = 1;
                    }),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),
          Expanded(
            child: result.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text('${purchaseError(e)} Retry'),
              ),
              data: (data) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(provider);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 100),
                  children: [
                    if (data.items.isEmpty)
                      const Center(child: Text('No purchases yet.')),
                    for (final p in data.items) ...[
                      PurchaseRow(p, () => openPurchase(context, p.id)),
                      const Divider(height: 1, color: divider),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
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
          ),
        ],
      ),
    );
  }
}

class SupplierPurchases extends ConsumerStatefulWidget {
  const SupplierPurchases(this.id, {super.key});
  final String id;
  @override
  ConsumerState<SupplierPurchases> createState() => _SupplierHistory();
}

class _SupplierHistory extends ConsumerState<SupplierPurchases> {
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final provider = purchaseListProvider((
      status: '',
      supplier: widget.id,
      page: page,
    ));
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Retry purchases'),
          ),
          data: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Purchases',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: navy,
                  ),
                ),
              ),
              if (data.items.isEmpty)
                const ListTile(title: Text('No purchases yet.')),
              for (final Purchase p in data.items)
                PurchaseRow(p, () => openPurchase(context, p.id)),
              if (page > 1 || page * 20 < data.total)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (page > 1)
                      TextButton(
                        onPressed: () => setState(() => page--),
                        child: const Text("Previous"),
                      ),
                    if (page * 20 < data.total)
                      TextButton(
                        onPressed: () => setState(() => page++),
                        child: const Text("Next"),
                      ),
                  ],
                ),
            ],
          ),
        );
  }
}
