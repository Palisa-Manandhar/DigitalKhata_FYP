import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:digital_khata/core/api/api_exception.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category.dart';
import '../../products/providers/product_detail_provider.dart';
import '../providers/category_provider.dart';
import '../widgets/category_name_sheet.dart';
import '../../shop/widgets/shop_states.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});
  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  bool busy = false;
  void done(String message) {
    refreshStock(ref);
    ref.invalidate(productDetailProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> edit([Category? category]) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: white,
      builder: (_) => CategoryNameSheet(category: category),
    );
    if (mounted && result != null) done(result);
  }

  Future<void> defaults() async {
    setState(() => busy = true);
    try {
      await ref.read(categoryRepositoryProvider).defaults();
      if (mounted) done('Common categories added');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is ApiException ? e.message : 'Could not add categories.',
            ),
            action: SnackBarAction(label: 'Try again', onPressed: defaults),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Categories')),
    body: SafeArea(
      child: ref
          .watch(categoriesProvider)
          .when(
            loading: () => const ShopLoading(),
            error: (e, _) =>
                ShopError(e, () => ref.invalidate(categoriesProvider)),
            data: (rows) => Column(
              children: [
                Expanded(
                  child: rows.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            child: Column(
                              spacing: 12,
                              children: [
                                const Text(
                                  'No categories yet',
                                  style: TextStyle(
                                    color: navy,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextButton(
                                  onPressed: busy ? null : defaults,
                                  child: Text(
                                    busy ? 'Adding…' : 'Add common categories',
                                    style: const TextStyle(color: tealDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, _) =>
                              const Divider(height: 1, color: divider),
                          itemBuilder: (ctx, i) {
                            final c = rows[i];
                            return ListTile(
                              tileColor: white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 4,
                              ),
                              title: Text(
                                c.name,
                                style: const TextStyle(
                                  color: navy,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${c.productCount} ${c.productCount == 1 ? 'product' : 'products'}',
                              ),
                              trailing: const Icon(
                                Icons.chevron_right,
                                color: tealDark,
                              ),
                              onTap: () => edit(c),
                            );
                          },
                        ),
                ),
                ShopButton('+ Add category', busy ? null : () => edit()),
              ],
            ),
          ),
    ),
  );
}
