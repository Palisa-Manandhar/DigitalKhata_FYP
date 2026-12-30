import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../shop/widgets/shop_states.dart';
import '../../shopkeeper/widgets/initials_avatar.dart';
import '../providers/customer_provider.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});
  static const path = '/shop/customers';
  @override
  ConsumerState<CustomersScreen> createState() => _CustomersState();
}

class _CustomersState extends ConsumerState<CustomersScreen> {
  final search = TextEditingController();
  final scroll = ScrollController();
  Timer? timer;
  int page = 1;
  String term = '';
  bool archived = false;

  @override
  void dispose() {
    timer?.cancel();
    scroll.dispose();
    search.dispose();
    super.dispose();
  }

  void showPage(int number) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => page = number);
  }

  void resetQuery() {
    timer?.cancel();
    term = search.text.trim();
    showPage(1);
  }

  Future<void> add() async {
    FocusScope.of(context).unfocus();
    final saved = await context.push<bool>('${CustomersScreen.path}/new');
    if (mounted && saved == true) {
      archived = false;
      search.clear();
      resetQuery();
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = (
      search: term,
      status: archived ? 'ARCHIVED' : 'ACTIVE',
      page: page,
    );
    final result = ref.watch(customerListProvider(query));
    final count = result.isReloading ? null : result.value?.activeCount;
    return Scaffold(
      backgroundColor: mint,
      appBar: AppBar(title: const Text('Customers')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: teal,
        foregroundColor: white,
        onPressed: add,
        icon: const Icon(Icons.add),
        label: const Text('Add customer'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              ref.invalidate(customerListProvider(query));
              await ref.read(customerListProvider(query).future);
            } catch (_) {
              /* The provider renders a retry action. */
            }
          },
          child: CustomScrollView(
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      if (count != null)
                        Text(
                          '$count active ${count == 1 ? "customer" : "customers"}',
                          style: const TextStyle(
                            fontSize: 16,
                            color: tealDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      TextField(
                        controller: search,
                        maxLength: 100,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search by name or phone',
                          prefixIcon: const Icon(Icons.search),
                          counterText: '',
                          filled: true,
                          fillColor: white,
                          border: const OutlineInputBorder(),
                          suffixIcon: search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    search.clear();
                                    resetQuery();
                                  },
                                ),
                        ),
                        onSubmitted: (_) => resetQuery(),
                        onChanged: (_) {
                          timer?.cancel();
                          setState(() {});
                          timer = Timer(
                            const Duration(milliseconds: 350),
                            resetQuery,
                          );
                        },
                      ),
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          selectedBackgroundColor: tealDark,
                          selectedForegroundColor: white,
                        ),
                        segments: const [
                          ButtonSegment(value: false, label: Text('Active')),
                          ButtonSegment(value: true, label: Text('Archived')),
                        ],
                        selected: {archived},
                        onSelectionChanged: (choice) {
                          archived = choice.first;
                          resetQuery();
                        },
                      ),
                    ],
                  ),
                ),
              ),
              ...result.when<List<Widget>>(
                loading: () => [
                  const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  ),
                ],
                error: (e, _) => [
                  SliverToBoxAdapter(
                    child: ShopError(
                      e,
                      () => ref.invalidate(customerListProvider(query)),
                    ),
                  ),
                ],
                data: (data) => [
                  if (data.items.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 40,
                          horizontal: 28,
                        ),
                        child: Text(
                          term.isNotEmpty || page > 1
                              ? 'No matching customers'
                              : archived
                              ? 'No archived customers'
                              : 'No customers yet. Tap Add customer to save your first contact.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: muted, fontSize: 16),
                        ),
                      ),
                    ),
                  SliverList.separated(
                    itemCount: data.items.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: divider),
                    itemBuilder: (ctx, index) {
                      final c = data.items[index];
                      return ListTile(
                        tileColor: white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 6,
                        ),
                        leading: InitialsAvatar(c.fullName),
                        title: Text(
                          c.fullName,
                          style: const TextStyle(
                            color: navy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(c.phone),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: tealDark,
                        ),
                        onTap: () async {
                          await context.push('${CustomersScreen.path}/${c.id}');
                          if (!mounted) return;
                          final latest = ref
                              .read(customerListProvider(query))
                              .value;
                          if (page > 1 &&
                              latest != null &&
                              latest.items.isEmpty) {
                            showPage(page - 1);
                          }
                        },
                      );
                    },
                  ),
                  if (page > 1 || page * 20 < data.total)
                    SliverToBoxAdapter(
                      child: Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        children: [
                          TextButton(
                            onPressed: page > 1
                                ? () => showPage(page - 1)
                                : null,
                            child: const Text('Previous'),
                          ),
                          TextButton(
                            onPressed: page * 20 < data.total
                                ? () => showPage(page + 1)
                                : null,
                            child: const Text('Next'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
    );
  }
}
