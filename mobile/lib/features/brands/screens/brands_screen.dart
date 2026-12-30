import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../models/brand.dart';
import '../../shop/widgets/shop_states.dart';
import '../providers/brand_provider.dart';
import '../widgets/brand_name_sheet.dart';

Future<Brand?> pickBrand(
  BuildContext context, {
  bool filter = false,
  String category = '',
}) => showModalBottomSheet<Brand>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (ctx) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
    child: FractionallySizedBox(
      heightFactor: .96,
      child: BrandsScreen(picker: true, filter: filter, category: category),
    ),
  ),
);

class BrandsScreen extends ConsumerStatefulWidget {
  const BrandsScreen({
    super.key,
    this.picker = false,
    this.filter = false,
    this.category = '',
  });
  final bool picker, filter;
  final String category;
  @override
  ConsumerState<BrandsScreen> createState() => _BrandsState();
}

class _BrandsState extends ConsumerState<BrandsScreen> {
  final searchController = TextEditingController();
  String search = '';
  late String status = widget.filter ? 'ALL' : 'ACTIVE';
  int page = 1;
  Timer? timer;
  @override
  void dispose() {
    timer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<void> add() async {
    FocusScope.of(context).unfocus();
    final brand = await editBrand(context);
    if (!mounted || brand == null) return;
    if (widget.picker) {
      Navigator.pop(context, brand);
      return;
    }
    timer?.cancel();
    searchController.clear();
    setState(() {
      status = 'ACTIVE';
      search = '';
      page = 1;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${brand.name} added')));
  }

  @override
  Widget build(BuildContext context) {
    final query = (
      search: search,
      status: status,
      page: page,
      category: widget.category,
    );
    final result = ref.watch(brandsProvider(query));
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              TextField(
                controller: searchController,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                key: const ValueKey('brand-search'),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search brands',
                  filled: true,
                  fillColor: white,
                  border: OutlineInputBorder(),
                ),
                onChanged: (text) {
                  timer?.cancel();
                  timer = Timer(
                    const Duration(milliseconds: 300),
                    () => setState(() {
                      search = text.trim();
                      page = 1;
                    }),
                  );
                },
              ),
              if (!widget.picker)
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: tealDark,
                    selectedForegroundColor: white,
                  ),
                  segments: const [
                    ButtonSegment(value: 'ACTIVE', label: Text('Active')),
                    ButtonSegment(value: 'INACTIVE', label: Text('Inactive')),
                    ButtonSegment(value: 'ALL', label: Text('All')),
                  ],
                  selected: {status},
                  onSelectionChanged: (v) => setState(() {
                    status = v.first;
                    page = 1;
                  }),
                ),
            ],
          ),
        ),
        if (widget.picker && MediaQuery.viewInsetsOf(context).bottom == 0)
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            children: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, const Brand(id: '', name: '')),
                child: Text(widget.filter ? 'All brands' : 'No brand'),
              ),
              if (widget.filter)
                TextButton(
                  onPressed: () => Navigator.pop(
                    context,
                    const Brand(id: 'UNBRANDED', name: 'Unbranded'),
                  ),
                  child: const Text('Unbranded'),
                ),
            ],
          ),
        Expanded(
          child: result.when(
            loading: () => const ShopLoading(),
            error: (e, _) =>
                ShopError(e, () => ref.invalidate(brandsProvider(query))),
            data: (data) => ListView.separated(
              key: ValueKey(query),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemCount: data.items.length + 1,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: divider),
              itemBuilder: (context, index) {
                if (index == data.items.length) {
                  return Column(
                    children: [
                      if (data.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            search.isNotEmpty
                                ? 'No matching brands'
                                : status == 'INACTIVE'
                                ? 'No inactive brands'
                                : 'No brands yet',
                          ),
                        ),
                      if (page > 1 || page * 30 < data.total)
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: page > 1
                                  ? () => setState(() => page--)
                                  : null,
                              child: const Text('Previous'),
                            ),
                            TextButton(
                              onPressed: page * 30 < data.total
                                  ? () => setState(() => page++)
                                  : null,
                              child: const Text('Next'),
                            ),
                          ],
                        ),
                    ],
                  );
                }
                final b = data.items[index];
                return ListTile(
                  tileColor: white,
                  title: Text(
                    b.label,
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    b.inCategory
                        ? 'Used in this category'
                        : '${b.productCount} ${b.productCount == 1 ? "product" : "products"}',
                  ),
                  trailing: widget.picker
                      ? null
                      : const Icon(Icons.chevron_right, color: tealDark),
                  onTap: () {
                    if (widget.picker) {
                      Navigator.pop(context, b);
                    } else {
                      context.push('/shop/brands/${b.id}');
                    }
                  },
                );
              },
            ),
          ),
        ),
        if (!widget.filter)
          ShopButton(widget.picker ? '+ Add new brand' : '+ Add brand', add),
      ],
    );
    if (widget.picker) return Material(color: mint, child: content);
    return Scaffold(
      appBar: AppBar(title: const Text('Brands')),
      body: SafeArea(child: content),
    );
  }
}
