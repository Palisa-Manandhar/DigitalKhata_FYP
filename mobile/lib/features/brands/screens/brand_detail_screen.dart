import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/brand_provider.dart';
import '../../products/screens/stock_screen.dart';
import '../../shop/widgets/shop_states.dart';
import '../widgets/brand_name_sheet.dart';
import '../models/brand.dart';
import '../../../core/api/api_exception.dart';

class BrandDetailScreen extends ConsumerStatefulWidget {
  const BrandDetailScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<BrandDetailScreen> createState() => _DetailState();
}

class _DetailState extends ConsumerState<BrandDetailScreen> {
  bool busy = false;
  Future<void> toggle(Brand b) async {
    final action = b.active ? 'Deactivate' : 'Reactivate';
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$action ${b.name}?'),
        content: Text(
          b.active
              ? 'Existing products will keep this brand. It will be hidden when choosing new brands.'
              : 'You can assign this brand to products again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (!mounted || yes != true || busy) return;
    setState(() => busy = true);
    try {
      await ref.read(brandRepositoryProvider).setActive(b.id, !b.active);
      if (mounted) refreshBrands(ref);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is ApiException
                  ? e.message
                  : 'Could not update brand. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(brandProvider(widget.id));
    final brand = result.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(brand?.name ?? 'Brand'),
        actions: [
          if (brand != null)
            IconButton(
              tooltip: 'Edit brand',
              onPressed: busy ? null : () => editBrand(context, brand),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: result.when(
          loading: () => const ShopLoading(),
          error: (e, _) =>
              ShopError(e, () => ref.invalidate(brandProvider(widget.id))),
          data: (b) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${b.active ? "Active" : "Inactive"} · ${b.productCount} ${b.productCount == 1 ? "product" : "products"}',
                      ),
                    ),
                    TextButton(
                      onPressed: busy ? null : () => toggle(b),
                      child: Text(
                        busy
                            ? 'Saving…'
                            : b.active
                            ? 'Deactivate'
                            : 'Reactivate',
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: StockScreen(brandId: b.id)),
            ],
          ),
        ),
      ),
    );
  }
}
