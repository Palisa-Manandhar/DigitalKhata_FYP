import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/supplier_list_provider.dart';

import '../data/supplier_repository.dart';

import 'dart:async';

import '../widgets/supplier_row.dart';
import 'supplier_form_screen.dart';
import 'supplier_detail_screen.dart';

class SuppliersScreen extends ConsumerStatefulWidget {
  const SuppliersScreen({super.key});
  @override
  ConsumerState<SuppliersScreen> createState() => _ListState();
}

class _ListState extends ConsumerState<SuppliersScreen> {
  Timer? timer;
  String search = '', status = 'ACTIVE';
  int page = 1;
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void open(Widget w) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => w));
  @override
  Widget build(BuildContext context) {
    final query = (search: search, status: status, page: page);
    final result = ref.watch(supplierListProvider(query));
    return Scaffold(
      backgroundColor: mint,
      appBar: AppBar(
        title: const Text('Suppliers'),
        actions: [
          DropdownButton<String>(
            value: status,
            underline: const SizedBox(),
            items: [
              for (final e in const {
                'ACTIVE': 'Active',
                'INACTIVE': 'Hidden',
                'ALL': 'All',
              }.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() {
              status = v!;
              page = 1;
            }),
          ),
          const SizedBox(width: 16),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: teal,
        foregroundColor: white,
        onPressed: () => open(const SupplierFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Add supplier'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search by name or phone',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: white,
                ),
                onChanged: (v) {
                  timer?.cancel();
                  timer = Timer(
                    const Duration(milliseconds: 400),
                    () => setState(() {
                      search = v.trim();
                      page = 1;
                    }),
                  );
                },
              ),
            ),
            Expanded(
              child: result.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: TextButton(
                    onPressed: () =>
                        ref.invalidate(supplierListProvider(query)),
                    child: Text('${supplierError(e)} Retry'),
                  ),
                ),
                data: (data) => RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(supplierListProvider);
                  },
                  child: ListView(
                    key: ValueKey(query),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 100),
                    children: [
                      if (data.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(28),
                          child: Text(
                            search.isEmpty && status == 'ACTIVE' && page == 1
                                ? 'No suppliers yet. Add the wholesalers you buy from.'
                                : 'No matching suppliers',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: slate, fontSize: 17),
                          ),
                        ),
                      for (final s in data.items) ...[
                        SupplierRow(s, () => open(SupplierDetailScreen(s.id))),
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
      ),
    );
  }
}
